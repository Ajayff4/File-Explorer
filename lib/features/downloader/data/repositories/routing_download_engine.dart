import 'dart:async';

import 'package:file_explorer/features/downloader/domain/entities/download_task.dart';
import 'package:file_explorer/features/downloader/domain/repositories/direct_download_engine.dart';
import 'package:file_explorer/features/downloader/domain/repositories/download_engine.dart';

enum _EngineRoute { direct, media }

/// Sends direct file URLs to [DirectDownloadEngine] and media-site URLs to the
/// optional yt-dlp [DownloadEngine], while exposing one event stream and one
/// control surface to the controller.
class RoutingDownloadEngine implements DownloadEngine {
  RoutingDownloadEngine({
    required DirectDownloadEngine direct,
    DownloadEngine? media,
  })  : _direct = direct,
        _media = media;

  final DirectDownloadEngine _direct;
  final DownloadEngine? _media;
  final Map<String, _EngineRoute> _routes = {};
  final List<StreamSubscription<DownloaderEvent>> _subscriptions = [];

  StreamController<DownloaderEvent>? _events;

  @override
  Stream<DownloaderEvent> events() {
    final existing = _events;
    if (existing != null) {
      return existing.stream;
    }
    final controller = StreamController<DownloaderEvent>.broadcast();
    void forward(DownloaderEvent event) {
      if (!controller.isClosed) {
        controller.add(event);
      }
      if (_isTerminal(event.kind)) {
        _routes.remove(event.taskId);
      }
    }

    _subscriptions.add(_direct.events().listen(forward));
    final media = _media;
    if (media != null) {
      _subscriptions.add(media.events().listen(forward));
    }
    _events = controller;
    return controller.stream;
  }

  @override
  Future<void> start({
    required String taskId,
    required String url,
    required DownloadMediaType mediaType,
    required String outputDirectory,
    DownloadQuality quality = DownloadQuality.auto,
    DownloadAudioFormat audioFormat = DownloadAudioFormat.original,
    bool playlist = false,
  }) {
    if (mediaType == DownloadMediaType.file) {
      _routes[taskId] = _EngineRoute.direct;
      return _direct.start(
        taskId: taskId,
        url: url,
        outputDirectory: outputDirectory,
      );
    }

    final media = _media;
    if (media == null) {
      return Future<void>.error(
        StateError(
          'Media downloads are not available in this build',
        ),
      );
    }
    _routes[taskId] = _EngineRoute.media;
    return media.start(
      taskId: taskId,
      url: url,
      mediaType: mediaType,
      outputDirectory: outputDirectory,
      quality: quality,
      audioFormat: audioFormat,
      playlist: playlist,
    );
  }

  @override
  Future<void> cancel(String taskId) {
    return _routeFor(taskId).cancel(taskId);
  }

  @override
  Future<void> pause(String taskId) {
    return _routeFor(taskId).pause(taskId);
  }

  @override
  Future<void> resume(String taskId) {
    return _routeFor(taskId).resume(taskId);
  }

  _ControllerRoute _routeFor(String taskId) {
    if (_routes[taskId] == _EngineRoute.media) {
      final media = _media;
      if (media != null) {
        return _ControllerRoute.media(media);
      }
    }
    return _ControllerRoute.direct(_direct);
  }

  @override
  Future<MediaInfo> resolve({
    required String url,
    required DownloadMediaType mediaType,
  }) {
    final media = _media;
    if (media == null) {
      return Future<MediaInfo>.error(
        StateError(
          'Media downloads are not available in this build',
        ),
      );
    }
    return media.resolve(url: url, mediaType: mediaType);
  }

  @override
  Future<bool> hasCookies() async {
    final media = _media;
    if (media == null) {
      return false;
    }
    return media.hasCookies();
  }

  @override
  Future<void> importCookies(String content) async {
    await _media?.importCookies(content);
  }

  @override
  Future<void> clearCookies() async {
    await _media?.clearCookies();
  }

  bool _isTerminal(DownloaderEventKind kind) {
    return switch (kind) {
      DownloaderEventKind.completed ||
      DownloaderEventKind.failed ||
      DownloaderEventKind.cancelled =>
        true,
      DownloaderEventKind.resolved ||
      DownloaderEventKind.progress ||
      DownloaderEventKind.paused =>
        false,
    };
  }
}

class _ControllerRoute {
  _ControllerRoute._(this._direct, this._media);

  factory _ControllerRoute.direct(DirectDownloadEngine direct) {
    return _ControllerRoute._(direct, null);
  }

  factory _ControllerRoute.media(DownloadEngine media) {
    return _ControllerRoute._(null, media);
  }

  final DirectDownloadEngine? _direct;
  final DownloadEngine? _media;

  Future<void> cancel(String taskId) {
    final direct = _direct;
    if (direct != null) {
      return direct.cancel(taskId);
    }
    return _media!.cancel(taskId);
  }

  Future<void> pause(String taskId) {
    final direct = _direct;
    if (direct != null) {
      return direct.pause(taskId);
    }
    return _media!.pause(taskId);
  }

  Future<void> resume(String taskId) {
    final direct = _direct;
    if (direct != null) {
      return direct.resume(taskId);
    }
    return _media!.resume(taskId);
  }
}
