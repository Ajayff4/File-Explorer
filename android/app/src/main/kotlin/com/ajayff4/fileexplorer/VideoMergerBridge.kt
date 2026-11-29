package com.ajayff4.fileexplorer

import android.content.Context
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.media.MediaMuxer
import android.media.MediaScannerConnection
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

private const val videoMergerChannel = "com.ajayff4.fileexplorer/video_merger"
private const val videoMergerEventsChannel =
    "com.ajayff4.fileexplorer/video_merger/events"

private val mergeExecutor = Executors.newCachedThreadPool()
private val mergeMainHandler = Handler(Looper.getMainLooper())
private val activeMergeJobs = ConcurrentHashMap<String, VideoMergeJob>()

@Volatile
private var mergerEventSink: EventChannel.EventSink? = null

internal class MergeProgressReporter(
    private val onProgress: (
        fraction: Double?,
        message: String?,
        currentPath: String?,
        force: Boolean,
    ) -> Unit,
) {
    fun report(
        fraction: Double?,
        message: String? = null,
        currentPath: String? = null,
        force: Boolean = false,
    ) {
        onProgress(fraction, message, currentPath, force)
    }
}

internal class VideoMergeJob(val id: String) {
    val cancelled = AtomicBoolean(false)

    @Volatile
    var process: Process? = null

    var lastProgressAt = 0L
}

internal class MergeCancelledException : Exception("Merge cancelled")

internal class MergeIncompatibleException(message: String) : Exception(message)

fun setupVideoMergerBridge(activity: MainActivity, flutterEngine: FlutterEngine) {
    val context = activity.applicationContext

    MethodChannel(
        flutterEngine.dartExecutor.binaryMessenger,
        videoMergerChannel,
    ).setMethodCallHandler { call, result ->
        when (call.method) {
            "merge" -> {
                val id = call.argument<String>("id")
                val sourcePaths = call.argument<List<String>>("sourcePaths")
                val outputPath = call.argument<String>("outputPath")
                val allowFallback =
                    call.argument<Boolean>("allowReencodeFallback") ?: true
                val outputFormat =
                    call.argument<String>("outputFormat")?.lowercase() ?: "mp4"
                if (id.isNullOrBlank() ||
                    sourcePaths == null ||
                    sourcePaths.size < 2 ||
                    outputPath.isNullOrBlank()
                ) {
                    result.error(
                        "invalid_arguments",
                        "id, at least two sourcePaths, and outputPath are required",
                        null,
                    )
                } else if (activeMergeJobs.containsKey(id)) {
                    result.error(
                        "merge_in_progress",
                        "A merge with this id is already running",
                        null,
                    )
                } else {
                    val job = VideoMergeJob(id)
                    activeMergeJobs[id] = job
                    mergeExecutor.execute {
                        var response: Map<String, Any?>? = null
                        var errorCode: String? = null
                        var errorMessage: String? = null
                        try {
                            response = mergeVideos(
                                context = context,
                                job = job,
                                sourcePaths = sourcePaths,
                                outputPath = outputPath,
                                allowFallback = allowFallback,
                                outputFormat = outputFormat,
                            ) { fraction, message, currentPath ->
                                reportProgress(
                                    job,
                                    fraction,
                                    message,
                                    currentPath,
                                )
                            }
                        } catch (error: MergeCancelledException) {
                            errorCode = "cancelled"
                            errorMessage = "Merge cancelled"
                        } catch (error: MergeIncompatibleException) {
                            errorCode = "incompatible"
                            errorMessage = error.message
                                ?: "These clips are not compatible"
                        } catch (error: Throwable) {
                            errorCode = "merge_failed"
                            errorMessage = error.message
                                ?: "Could not merge the selected videos"
                        } finally {
                            activeMergeJobs.remove(id, job)
                        }

                        val finalResponse = response
                        val finalCode = errorCode
                        val finalMessage = errorMessage
                        mergeMainHandler.post {
                            if (finalCode == null) {
                                result.success(finalResponse)
                            } else {
                                result.error(finalCode, finalMessage, null)
                            }
                        }
                    }
                }
            }
            "cancel" -> {
                val id = call.argument<String>("id")
                val job = id?.let { activeMergeJobs[it] }
                if (job == null) {
                    result.success(false)
                } else {
                    job.cancelled.set(true)
                    job.process?.destroy()
                    result.success(true)
                }
            }
            else -> result.notImplemented()
        }
    }

    EventChannel(
        flutterEngine.dartExecutor.binaryMessenger,
        videoMergerEventsChannel,
    ).setStreamHandler(
        object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                mergerEventSink = events
            }

            override fun onCancel(arguments: Any?) {
                mergerEventSink = null
            }
        },
    )
}

private fun reportProgress(
    job: VideoMergeJob,
    fraction: Double?,
    message: String?,
    currentPath: String?,
    force: Boolean = false,
) {
    val now = SystemClock.elapsedRealtime()
    if (!force && now - job.lastProgressAt < 200L) {
        return
    }
    job.lastProgressAt = now
    val sink = mergerEventSink ?: return
    mergeMainHandler.post {
        if (mergerEventSink === sink) {
            sink.success(
                mapOf(
                    "id" to job.id,
                    "fraction" to fraction,
                    "message" to message,
                    "currentPath" to currentPath,
                ),
            )
        }
    }
}

private fun mergeVideos(
    context: Context,
    job: VideoMergeJob,
    sourcePaths: List<String>,
    outputPath: String,
    allowFallback: Boolean,
    outputFormat: String,
    report: (
        fraction: Double?,
        message: String?,
        currentPath: String?,
    ) -> Unit,
): Map<String, Any?> {
    if (job.cancelled.get()) {
        throw MergeCancelledException()
    }

    val sourceFiles = sourcePaths.map { File(it) }
    for (file in sourceFiles) {
        if (!file.isFile) {
            throw IOException("Missing source file: ${file.absolutePath}")
        }
    }

    val outputFile = File(outputPath)
    val parent = outputFile.parentFile
    if (parent != null && !parent.exists() && !parent.mkdirs()) {
        throw IOException("Could not create output folder")
    }
    if (parent != null && !parent.canWrite()) {
        throw IOException("Output folder is not writable")
    }

    val tempFile = File(
        parent,
        ".${outputFile.name}.${System.currentTimeMillis()}.part",
    )
    val reporter = MergeProgressReporter { fraction, message, currentPath, force ->
        if (force) {
            reportProgress(
                job,
                fraction,
                message,
                currentPath,
                force = true,
            )
        } else {
            reportProgress(job, fraction, message, currentPath)
        }
    }

    try {
        var reEncoded = false
        reporter.report(null, "Preparing clips", sourcePaths.first(), true)
        try {
            if (outputFormat == "mkv" || outputFormat == "mov") {
                if (!allowFallback || !ReencodeVideoMerger.isAvailable(context)) {
                    throw MergeIncompatibleException(
                        "MKV and MOV output require the bundled FFmpeg encoder",
                    )
                }
                reporter.report(null, "Re-encoding clips", sourcePaths.first(), true)
                ReencodeVideoMerger.merge(
                    context = context,
                    job = job,
                    sourcePaths = sourcePaths,
                    outputFile = tempFile,
                    outputFormat = outputFormat,
                    report = reporter,
                )
                reEncoded = true
            } else {
                mergeTrackCopy(job, sourcePaths, tempFile, reporter)
            }
        } catch (error: MergeCancelledException) {
            throw error
        } catch (error: Throwable) {
            if (outputFormat == "mkv" || outputFormat == "mov") {
                throw error
            }
            if (!allowFallback || !ReencodeVideoMerger.isAvailable(context)) {
                if (error is MergeIncompatibleException) {
                    throw error
                }
                throw MergeIncompatibleException(
                    error.message
                        ?: "These clips cannot be merged without re-encoding",
                )
            }
            if (job.cancelled.get()) {
                throw MergeCancelledException()
            }
            tempFile.delete()
            reporter.report(
                null,
                "Re-encoding clips",
                sourcePaths.first(),
                true,
            )
            ReencodeVideoMerger.merge(
                context = context,
                job = job,
                sourcePaths = sourcePaths,
                outputFile = tempFile,
                outputFormat = outputFormat,
                report = reporter,
            )
            reEncoded = true
        }

        if (job.cancelled.get()) {
            throw MergeCancelledException()
        }
        if (!tempFile.isFile || tempFile.length() <= 0L) {
            throw IOException("Merge produced an empty file")
        }
        if (outputFile.exists() && !outputFile.delete()) {
            throw IOException("Could not replace the existing output file")
        }
        if (!tempFile.renameTo(outputFile)) {
            tempFile.copyTo(outputFile, overwrite = true)
            tempFile.delete()
        }

        MediaScannerConnection.scanFile(
            context,
            arrayOf(outputFile.absolutePath),
            null,
            null,
        )
        reporter.report(1.0, "Merge complete", outputFile.absolutePath, true)
        return mapOf(
            "outputPath" to outputFile.absolutePath,
            "reEncoded" to reEncoded,
        )
    } finally {
        if (tempFile.exists()) {
            tempFile.delete()
        }
    }
}

private data class ClipInfo(
    val path: String,
    val name: String,
    val durationUs: Long,
    val rotation: Int,
    val videoIndex: Int,
    val videoFormat: MediaFormat,
    val audioIndex: Int?,
    val audioFormat: MediaFormat?,
)

private fun mergeTrackCopy(
    job: VideoMergeJob,
    sourcePaths: List<String>,
    outputFile: File,
    report: MergeProgressReporter,
) {
    val clips = sourcePaths.map { inspectClip(it) }
    validateCompatibility(clips)
    val totalDurationUs = clips.sumOf { it.durationUs }
    if (totalDurationUs <= 0L) {
        throw MergeIncompatibleException(
            "Could not determine clip durations for a lossless merge",
        )
    }

    val first = clips.first()
    var muxer: MediaMuxer? = null
    var muxerStarted = false
    try {
        val activeMuxer = MediaMuxer(
            outputFile.absolutePath,
            MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4,
        )
        muxer = activeMuxer
        if (first.rotation != 0) {
            activeMuxer.setOrientationHint(first.rotation)
        }
        val outputVideoTrack = activeMuxer.addTrack(first.videoFormat)
        val outputAudioTrack = first.audioFormat?.let {
            activeMuxer.addTrack(it)
        }
        activeMuxer.start()
        muxerStarted = true

        var maxInputSize = 0
        for (clip in clips) {
            maxInputSize = maxOf(
                maxInputSize,
                clip.videoFormat.intOr(MediaFormat.KEY_MAX_INPUT_SIZE, 0),
                clip.audioFormat?.intOr(MediaFormat.KEY_MAX_INPUT_SIZE, 0) ?: 0,
            )
        }
        val bufferSize = maxOf(1024 * 1024, maxInputSize)
            .coerceAtMost(32 * 1024 * 1024)

        var offsetUs = 0L
        for ((index, clip) in clips.withIndex()) {
            if (job.cancelled.get()) {
                throw MergeCancelledException()
            }
            report.report(
                offsetUs.toDouble() / totalDurationUs,
                "Merging ${clip.name}",
                clip.path,
                true,
            )

            val extractor = MediaExtractor()
            var clipMaxUs = 0L
            try {
                extractor.setDataSource(clip.path)
                extractor.selectTrack(clip.videoIndex)
                clip.audioIndex?.let { extractor.selectTrack(it) }

                val buffer = ByteBuffer.allocateDirect(bufferSize)
                val bufferInfo = MediaCodec.BufferInfo()
                var startUs = Long.MIN_VALUE

                while (true) {
                    if (job.cancelled.get()) {
                        throw MergeCancelledException()
                    }
                    val trackIndex = extractor.sampleTrackIndex
                    if (trackIndex < 0) {
                        break
                    }
                    if (trackIndex != clip.videoIndex &&
                        trackIndex != clip.audioIndex
                    ) {
                        extractor.advance()
                        continue
                    }

                    buffer.clear()
                    val size = extractor.readSampleData(buffer, 0)
                    if (size < 0) {
                        break
                    }
                    val sampleUs = extractor.sampleTime
                    if (startUs == Long.MIN_VALUE) {
                        startUs = sampleUs
                    }
                    val relativeUs = sampleUs - startUs
                    val outputTrack = if (trackIndex == clip.videoIndex) {
                        outputVideoTrack
                    } else {
                        outputAudioTrack ?: run {
                            extractor.advance()
                            continue
                        }
                    }
                    bufferInfo.set(
                        0,
                        size,
                        offsetUs + relativeUs,
                        extractor.sampleFlags and
                            MediaExtractor.SAMPLE_FLAG_SYNC,
                    )
                    activeMuxer.writeSampleData(
                        outputTrack,
                        buffer,
                        bufferInfo,
                    )
                    if (relativeUs > clipMaxUs) {
                        clipMaxUs = relativeUs
                    }

                    val fraction = (
                        (offsetUs + relativeUs).toDouble() / totalDurationUs
                        ).coerceIn(0.0, 1.0)
                    report.report(fraction, "Merging ${clip.name}", clip.path)

                    extractor.advance()
                }

                if (startUs == Long.MIN_VALUE) {
                    throw IOException("No media samples found in ${clip.name}")
                }
            } finally {
                extractor.release()
            }

            offsetUs += maxOf(clip.durationUs, clipMaxUs + 1L)
            if (index == clips.lastIndex) {
                report.report(
                    1.0,
                    "Finalizing",
                    outputFile.absolutePath,
                    true,
                )
            }
        }
    } finally {
        val activeMuxer = muxer
        if (activeMuxer != null) {
            if (muxerStarted) {
                try {
                    activeMuxer.stop()
                } catch (_: Throwable) {
                    // Stop can throw while unwinding an earlier failure.
                }
            }
            activeMuxer.release()
        }
    }
}

private fun inspectClip(path: String): ClipInfo {
    val file = File(path)
    val extractor = MediaExtractor()
    val retriever = MediaMetadataRetriever()
    try {
        extractor.setDataSource(path)
        var videoIndex = -1
        var videoFormat: MediaFormat? = null
        var audioIndex = -1
        var audioFormat: MediaFormat? = null
        var durationUs = 0L

        for (index in 0 until extractor.trackCount) {
            val format = extractor.getTrackFormat(index)
            val mime = format.getString(MediaFormat.KEY_MIME) ?: continue
            if (format.containsKey(MediaFormat.KEY_DURATION)) {
                durationUs = maxOf(
                    durationUs,
                    format.getLong(MediaFormat.KEY_DURATION),
                )
            }
            if (mime.startsWith("video/") && videoIndex < 0) {
                val width = format.intOr(MediaFormat.KEY_WIDTH, 0)
                val height = format.intOr(MediaFormat.KEY_HEIGHT, 0)
                if (width > 0 && height > 0) {
                    videoIndex = index
                    videoFormat = format
                }
            } else if (mime.startsWith("audio/") && audioIndex < 0) {
                audioIndex = index
                audioFormat = format
            }
        }

        if (videoFormat == null) {
            throw MergeIncompatibleException(
                "${file.name} has no readable video track",
            )
        }

        var rotation = videoFormat.intOr(MediaFormat.KEY_ROTATION, 0)
        try {
            retriever.setDataSource(path)
            val metadataRotation = retriever
                .extractMetadata(
                    MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION,
                )
                ?.toIntOrNull()
            if (metadataRotation != null) {
                rotation = metadataRotation
            }
            val metadataDurationMs = retriever
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull()
            if (metadataDurationMs != null && metadataDurationMs > 0L) {
                durationUs = maxOf(durationUs, metadataDurationMs * 1000L)
            }
        } catch (_: Throwable) {
            // Metadata extraction is best-effort; track durations may suffice.
        }

        if (durationUs <= 0L) {
            throw MergeIncompatibleException(
                "Could not read the duration of ${file.name}",
            )
        }

        return ClipInfo(
            path = path,
            name = file.name,
            durationUs = durationUs,
            rotation = rotation,
            videoIndex = videoIndex,
            videoFormat = videoFormat,
            audioIndex = if (audioIndex >= 0) audioIndex else null,
            audioFormat = audioFormat,
        )
    } finally {
        extractor.release()
        retriever.release()
    }
}

private fun validateCompatibility(clips: List<ClipInfo>) {
    val first = clips.first()
    for (clip in clips.drop(1)) {
        if (clip.rotation != first.rotation) {
            throw MergeIncompatibleException(
                "${clip.name} has a different orientation",
            )
        }
        if (!videoFormatsMatch(first.videoFormat, clip.videoFormat)) {
            throw MergeIncompatibleException(
                "${clip.name} has a different video format. " +
                    "Clips must share the same codec, resolution, and " +
                    "codec settings.",
            )
        }
        if ((first.audioFormat == null) != (clip.audioFormat == null)) {
            throw MergeIncompatibleException(
                "${clip.name} does not match the audio layout of the first clip",
            )
        }
        val firstAudio = first.audioFormat
        val clipAudio = clip.audioFormat
        if (firstAudio != null &&
            clipAudio != null &&
            !audioFormatsMatch(firstAudio, clipAudio)
        ) {
            throw MergeIncompatibleException(
                "${clip.name} has a different audio format. " +
                    "Clips must share the same audio codec and channel layout.",
            )
        }
    }
}

private fun videoFormatsMatch(a: MediaFormat, b: MediaFormat): Boolean {
    if (!mimeMatches(a, b)) return false
    if (a.intOr(MediaFormat.KEY_WIDTH, 0) !=
        b.intOr(MediaFormat.KEY_WIDTH, 0)
    ) {
        return false
    }
    if (a.intOr(MediaFormat.KEY_HEIGHT, 0) !=
        b.intOr(MediaFormat.KEY_HEIGHT, 0)
    ) {
        return false
    }
    return buffersMatch(a, b, "csd-0") && buffersMatch(a, b, "csd-1")
}

private fun audioFormatsMatch(a: MediaFormat, b: MediaFormat): Boolean {
    if (!mimeMatches(a, b)) return false
    if (a.intOr(MediaFormat.KEY_SAMPLE_RATE, 0) !=
        b.intOr(MediaFormat.KEY_SAMPLE_RATE, 0)
    ) {
        return false
    }
    if (a.intOr(MediaFormat.KEY_CHANNEL_COUNT, 0) !=
        b.intOr(MediaFormat.KEY_CHANNEL_COUNT, 0)
    ) {
        return false
    }
    return buffersMatch(a, b, "csd-0")
}

private fun mimeMatches(a: MediaFormat, b: MediaFormat): Boolean {
    val aMime = a.getString(MediaFormat.KEY_MIME)
    val bMime = b.getString(MediaFormat.KEY_MIME)
    return aMime != null && aMime == bMime
}

private fun buffersMatch(a: MediaFormat, b: MediaFormat, key: String): Boolean {
    val aBuffer = a.byteBuffer(key)
    val bBuffer = b.byteBuffer(key)
    if (aBuffer == null || bBuffer == null) {
        return aBuffer == null && bBuffer == null
    }
    if (aBuffer.remaining() != bBuffer.remaining()) {
        return false
    }
    val aCopy = aBuffer.duplicate()
    val bCopy = bBuffer.duplicate()
    while (aCopy.hasRemaining()) {
        if (aCopy.get() != bCopy.get()) {
            return false
        }
    }
    return true
}

private fun MediaFormat.byteBuffer(key: String): ByteBuffer? {
    if (!containsKey(key)) return null
    return try {
        getByteBuffer(key)
    } catch (_: Throwable) {
        null
    }
}

private fun MediaFormat.intOr(key: String, fallback: Int): Int {
    if (!containsKey(key)) return fallback
    return try {
        getInteger(key)
    } catch (_: Throwable) {
        fallback
    }
}
