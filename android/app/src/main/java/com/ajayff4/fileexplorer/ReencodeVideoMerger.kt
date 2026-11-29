package com.ajayff4.fileexplorer

import android.content.Context
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import java.io.File
import java.io.IOException
import java.util.Locale

// Compiled ONLY into the `universal` flavor, which bundles the LGPL ffmpeg
// binary used by the downloader. This fallback re-encodes clips that the
// native MediaMuxer track-copy path cannot concatenate (different codecs,
// resolutions, or audio layouts). The standard flavor ships a no-op object.
internal object ReencodeVideoMerger {
    fun isAvailable(context: Context): Boolean {
        return resolveBinary(context) != null
    }

    fun merge(
        context: Context,
        job: VideoMergeJob,
        sourcePaths: List<String>,
        outputFile: File,
        outputFormat: String,
        report: MergeProgressReporter,
    ) {
        if (job.cancelled.get()) {
            throw MergeCancelledException()
        }
        val ffmpeg = ensureFfmpeg(context)
        val clips = sourcePaths.map { inspectClip(it) }
        val first = clips.first()
        val totalDurationUs = clips.sumOf { it.durationUs }
        if (totalDurationUs <= 0L) {
            throw IOException("Could not determine clip durations")
        }

        val width = first.displayWidth
        val height = first.displayHeight
        val frameRate = first.frameRate
            .takeIf { it in 1.0..120.0 }
            ?: 30.0

        val filters = StringBuilder()
        for ((index, clip) in clips.withIndex()) {
            filters
                .append("[$index:v:0]")
                .append(
                    "scale=$width:$height:" +
                        "force_original_aspect_ratio=decrease,",
                )
                .append("pad=$width:$height:(ow-iw)/2:(oh-ih)/2:color=black,")
                .append("setsar=1,fps=${formatNumber(frameRate)},")
                .append("format=yuv420p[v$index];")

            if (clip.hasAudio) {
                filters
                    .append("[$index:a:0]")
                    .append("aresample=48000,")
                    .append(
                        "aformat=sample_rates=48000:" +
                            "channel_layouts=stereo",
                    )
                    .append("[a$index];")
            } else {
                filters
                    .append("anullsrc=channel_layout=stereo:")
                    .append("sample_rate=48000,")
                    .append(
                        "aformat=sample_rates=48000:" +
                            "channel_layouts=stereo,",
                    )
                    .append(
                        "atrim=duration=${formatSeconds(clip.durationUs)}",
                    )
                    .append("[a$index];")
            }
        }
        for (index in clips.indices) {
            filters.append("[v$index][a$index]")
        }
        filters.append("concat=n=${clips.size}:v=1:a=1[vout][aout]")

        // Write into the app cache first: direct writes from a bundled
        // executable into shared storage can fail on some Android FUSE
        // setups. The finished file is copied to the user's destination
        // afterwards with ordinary Java file APIs.
        val tempOutput = File(context.cacheDir, "merge-${job.id}.${if (outputFormat == "mkv") "mkv" else if (outputFormat == "mov") "mov" else "mp4"}")
        tempOutput.delete()
        val command = mutableListOf(
            ffmpeg.absolutePath,
            "-y",
            "-hide_banner",
            "-loglevel",
            "error",
            "-nostdin",
        )
        for (path in sourcePaths) {
            command.add("-i")
            command.add(path)
        }
        command.addAll(
            listOf(
                "-filter_complex",
                filters.toString(),
                "-map",
                "[vout]",
                "-map",
                "[aout]",
                "-c:v",
                "mpeg4",
                "-q:v",
                "3",
                "-c:a",
                "aac",
                "-b:a",
                "160k",
                "-movflags",
                "+faststart",
                "-f",
                when (outputFormat) {
                    "mkv" -> "matroska"
                    "mov" -> "mov"
                    else -> "mp4"
                },
                "-progress",
                "pipe:1",
                "-nostats",
                tempOutput.absolutePath,
            ),
        )

        val process = ProcessBuilder(command).start()
        job.process = process
        if (job.cancelled.get()) {
            process.destroy()
        }

        val errorText = StringBuilder()
        val errorThread = Thread {
            try {
                process.errorStream.bufferedReader().useLines { lines ->
                    for (line in lines) {
                        synchronized(errorText) {
                            if (errorText.length > 12_000) {
                                errorText.delete(0, errorText.length - 8_000)
                            }
                            errorText.append(line).append('\n')
                        }
                    }
                }
            } catch (_: Throwable) {
                // The process ended; stderr text is only diagnostic.
            }
        }
        errorThread.start()

        var cancelled = false
        try {
            process.inputStream.bufferedReader().useLines { lines ->
                for (line in lines) {
                    if (job.cancelled.get()) {
                        cancelled = true
                        process.destroy()
                        break
                    }
                    if (line.startsWith("out_time_us=")) {
                        val outTimeUs = line
                            .substringAfter('=')
                            .toLongOrNull()
                        if (outTimeUs != null && outTimeUs >= 0L) {
                            val fraction = (
                                outTimeUs.toDouble() / totalDurationUs
                                ).coerceIn(0.0, 1.0)
                            report.report(
                                fraction,
                                "Re-encoding clips",
                                sourcePaths.first(),
                            )
                        }
                    }
                }
            }
        } finally {
            if (job.cancelled.get() || cancelled) {
                process.destroy()
            }
            val exitCode = process.waitFor()
            errorThread.join(1_000)
            job.process = null
            if (job.cancelled.get() || cancelled) {
                tempOutput.delete()
                throw MergeCancelledException()
            }
            if (exitCode != 0) {
                val fullDetail = synchronized(errorText) {
                    errorText.toString().trim()
                }
                android.util.Log.e(
                    "ReencodeVideoMerger",
                    "ffmpeg failed ($exitCode):\n$fullDetail",
                )
                tempOutput.delete()
                val detail = fullDetail
                    .lineSequence()
                    .lastOrNull { it.isNotBlank() }
                    ?.take(500)
                throw IOException(
                    if (detail.isNullOrBlank()) {
                        "FFmpeg could not re-encode these clips"
                    } else {
                        "FFmpeg could not re-encode these clips: $detail"
                    },
                )
            }
        }

        if (!tempOutput.isFile || tempOutput.length() <= 0L) {
            tempOutput.delete()
            throw IOException("FFmpeg produced an empty output file")
        }
        try {
            outputFile.parentFile?.mkdirs()
            tempOutput.copyTo(outputFile, overwrite = true)
        } finally {
            tempOutput.delete()
        }
        report.report(
            1.0,
            "Re-encoding complete",
            outputFile.absolutePath,
            true,
        )
    }

    private data class FfClipInfo(
        val durationUs: Long,
        val hasAudio: Boolean,
        val displayWidth: Int,
        val displayHeight: Int,
        val frameRate: Double,
    )

    private fun inspectClip(path: String): FfClipInfo {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(path)
            val rawWidth = retriever
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)
                ?.toIntOrNull() ?: 0
            val rawHeight = retriever
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)
                ?.toIntOrNull() ?: 0
            if (rawWidth <= 0 || rawHeight <= 0) {
                throw IOException("Could not read video dimensions")
            }
            val rotation = retriever
                .extractMetadata(
                    MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION,
                )
                ?.toIntOrNull() ?: 0
            val swapped = rotation == 90 || rotation == 270
            val width = (if (swapped) rawHeight else rawWidth)
                .let { it - (it % 2) }
                .coerceAtLeast(2)
            val height = (if (swapped) rawWidth else rawHeight)
                .let { it - (it % 2) }
                .coerceAtLeast(2)
            val durationMs = retriever
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull() ?: 0L
            val hasAudio = retriever
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_AUDIO) ==
                "yes"
            if (durationMs <= 0L) {
                throw IOException("Could not read clip duration")
            }
            return FfClipInfo(
                durationUs = durationMs * 1000L,
                hasAudio = hasAudio,
                displayWidth = width,
                displayHeight = height,
                frameRate = readFrameRate(path),
            )
        } finally {
            retriever.release()
        }
    }

    private fun readFrameRate(path: String): Double {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(path)
            for (index in 0 until extractor.trackCount) {
                val format = extractor.getTrackFormat(index)
                val mime = format.getString(MediaFormat.KEY_MIME) ?: continue
                if (!mime.startsWith("video/")) {
                    continue
                }
                if (!format.containsKey(MediaFormat.KEY_FRAME_RATE)) {
                    continue
                }
                return try {
                    format.getFloat(MediaFormat.KEY_FRAME_RATE).toDouble()
                } catch (_: Throwable) {
                    try {
                        format.getInteger(MediaFormat.KEY_FRAME_RATE).toDouble()
                    } catch (_: Throwable) {
                        0.0
                    }
                }
            }
        } catch (_: Throwable) {
            // Frame rate is a hint; 30 fps is a safe fallback.
        } finally {
            extractor.release()
        }
        return 0.0
    }

    // Android 10+ enforces W^X: files in the writable app home cannot be
    // executed. Native libraries are extracted into the read-only, executable
    // `nativeLibraryDir` at install time, so the bundled binary is shipped as
    // `jniLibs/<abi>/libffmpeg.so` and executed from there.
    private fun resolveBinary(context: Context): File? {
        val libraryDir = context.applicationInfo.nativeLibraryDir ?: return null
        val target = File(libraryDir, "libffmpeg.so")
        return target.takeIf { it.isFile && it.length() > 0L && it.canExecute() }
    }

    private fun ensureFfmpeg(context: Context): File {
        return resolveBinary(context) ?: throw IOException(
            "The bundled FFmpeg binary is missing or not executable",
        )
    }

    private fun formatSeconds(durationUs: Long): String {
        return String.format(
            Locale.US,
            "%.3f",
            durationUs / 1_000_000.0,
        )
    }

    private fun formatNumber(value: Double): String {
        return String.format(Locale.US, "%.3f", value)
            .trimEnd('0')
            .trimEnd('.')
    }
}
