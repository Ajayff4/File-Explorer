package com.ajayff4.fileexplorer

import android.content.Context
import java.io.File
import java.io.IOException

// Compiled ONLY into the `standard` (Play Store) flavor. Video merging uses
// the native MediaExtractor/MediaMuxer track-copy path in both flavors; the
// re-encode fallback exists only where the bundled LGPL ffmpeg binary ships.
internal object ReencodeVideoMerger {
    fun isAvailable(@Suppress("UNUSED_PARAMETER") context: Context): Boolean = false

    fun merge(
        @Suppress("UNUSED_PARAMETER") context: Context,
        @Suppress("UNUSED_PARAMETER") job: VideoMergeJob,
        @Suppress("UNUSED_PARAMETER") sourcePaths: List<String>,
        @Suppress("UNUSED_PARAMETER") outputFile: File,
        @Suppress("UNUSED_PARAMETER") report: MergeProgressReporter,
    ) {
        throw IOException(
            "The re-encode fallback is not available in this build",
        )
    }
}
