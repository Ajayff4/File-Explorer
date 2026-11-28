import 'package:file_explorer/features/downloader/domain/repositories/download_engine.dart';

/// Media-site engine (yt-dlp/Python) with its own updater.
///
/// Kept separate from [DownloadEngine] so the always-built HTTP engine and the
/// routing layer never reference media-engine-only types.
abstract interface class MediaDownloadEngine implements DownloadEngine {
  /// Checks PyPI for a newer yt-dlp release than the one bundled in the app.
  Future<MediaEngineUpdateInfo> checkUpdate();

  /// Downloads the latest yt-dlp release into app storage and loads it.
  Future<MediaEngineApplyResult> applyUpdate();
}

/// Result of a media-engine update check.
class MediaEngineUpdateInfo {
  const MediaEngineUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.updateAvailable,
    this.error,
  });

  final String currentVersion;
  final String latestVersion;
  final bool updateAvailable;
  final String? error;

  bool get hasError => error != null && error!.isNotEmpty;
}

/// Result of applying a media-engine update.
class MediaEngineApplyResult {
  const MediaEngineApplyResult({
    required this.applied,
    required this.version,
    this.message,
  });

  final bool applied;
  final String version;
  final String? message;
}
