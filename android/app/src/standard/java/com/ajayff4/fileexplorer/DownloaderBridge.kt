package com.ajayff4.fileexplorer

import io.flutter.embedding.engine.FlutterEngine

// Compiled ONLY into the `standard` (Play Store) flavor. The yt-dlp media
// engine is excluded from this flavor, so this is intentionally a no-op: no
// MethodChannel, no EventChannel, no Chaquopy/Python glue, no ffmpeg. The
// direct HTTP/HTTPS downloader is Dart-only and needs no native bridge. The
// matching real implementation lives in
// src/universal/java/.../DownloaderBridge.kt. MainActivity calls this same
// signature; here it does nothing, guaranteeing zero media-engine traces in
// the `standard` APK.
fun maybeSetupDownloaderBridge(activity: MainActivity, flutterEngine: FlutterEngine) {
    // intentionally empty
}
