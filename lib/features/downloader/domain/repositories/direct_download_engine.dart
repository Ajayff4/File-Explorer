import 'package:file_explorer/features/downloader/domain/repositories/download_engine.dart';

/// Downloads a direct HTTP/HTTPS file URL without media extraction.
///
/// Implementations stream bytes to [outputDirectory] and emit
/// [DownloaderEvent]s keyed by task id, matching the media engine contract so
/// the queue and UI stay shared.
abstract interface class DirectDownloadEngine {
  Stream<DownloaderEvent> events();

  Future<void> start({
    required String taskId,
    required String url,
    required String outputDirectory,
  });

  Future<void> cancel(String taskId);

  Future<void> pause(String taskId);

  Future<void> resume(String taskId);
}
