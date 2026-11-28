import 'dart:async';
import 'dart:io';

import 'package:file_explorer/features/downloader/domain/repositories/direct_download_engine.dart';
import 'package:file_explorer/features/downloader/domain/repositories/download_engine.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Streams direct HTTP/HTTPS file URLs to disk using [HttpClient].
///
/// Supports redirects, `Content-Disposition` filenames, byte-range resume,
/// pause/cancel, and throttled progress/speed events. Media-site extraction is
/// handled separately by the yt-dlp engine.
class HttpDirectDownloadEngine implements DirectDownloadEngine {
  HttpDirectDownloadEngine({
    HttpClient? client,
    Duration progressInterval = const Duration(milliseconds: 250),
  })  : _client = client ??
            (HttpClient()
              ..connectionTimeout = const Duration(seconds: 30)
              ..autoUncompress = true),
        _progressInterval = progressInterval;

  final HttpClient _client;
  final Duration _progressInterval;
  final StreamController<DownloaderEvent> _events =
      StreamController<DownloaderEvent>.broadcast();
  final Map<String, _DownloadState> _states = {};
  final Set<String> _reservedPaths = {};

  @override
  Stream<DownloaderEvent> events() => _events.stream;

  @override
  Future<void> start({
    required String taskId,
    required String url,
    required String outputDirectory,
  }) async {
    final previous = _states.remove(taskId);
    if (previous != null) {
      previous.cancelled = true;
      await previous.stop();
      _releaseReservation(previous);
    }
    final state = _DownloadState(
      taskId: taskId,
      url: url,
      outputDirectory: outputDirectory,
    );
    _states[taskId] = state;
    final run = _run(state, resumeAt: 0);
    state.runFuture = run;
    await run;
  }

  @override
  Future<void> cancel(String taskId) async {
    final state = _states[taskId];
    if (state == null) {
      return;
    }
    state.cancelled = true;
    await state.stop();
    await state.deletePartial();
    _forget(state);
    _releaseReservation(state);
    _emitCancelled(state);
  }

  @override
  Future<void> pause(String taskId) async {
    final state = _states[taskId];
    if (state == null || state.finished || state.paused) {
      return;
    }
    state.paused = true;
    await state.stop();
  }

  @override
  Future<void> resume(String taskId) async {
    final state = _states[taskId];
    if (state == null || state.finished || !state.paused) {
      return;
    }
    await state.runFuture;
    if (state.finished || !state.paused) {
      return;
    }
    state.paused = false;
    final run = _run(state, resumeAt: state.transferred);
    state.runFuture = run;
    await run;
  }

  Future<void> dispose() async {
    for (final state in _states.values) {
      state.cancelled = true;
      await state.stop();
      await state.deletePartial();
      _releaseReservation(state);
    }
    _states.clear();
    _client.close(force: true);
    await _events.close();
  }

  Future<void> _run(_DownloadState state, {required int resumeAt}) async {
    if (state.running) {
      return;
    }
    state.running = true;
    try {
      await _perform(state, resumeAt);
    } finally {
      state.running = false;
    }
  }

  Future<void> _perform(_DownloadState state, int resumeAt) async {
    try {
      final uri = Uri.parse(state.url);
      if (uri.scheme != 'http' && uri.scheme != 'https') {
        throw const FormatException(
          'Only http:// and https:// links can be downloaded',
        );
      }

      final request = await _client.getUrl(uri);
      state.request = request;
      request.followRedirects = true;
      request.maxRedirects = 5;
      request.headers.set(HttpHeaders.userAgentHeader, 'File Explorer/1.0');
      if (resumeAt > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$resumeAt-');
      }

      if (state.cancelled || state.paused) {
        request.abort();
        await _finishStopped(state);
        return;
      }

      final response = await request.close();
      state.request = null;

      if (state.cancelled || state.paused) {
        await _discardResponse(response);
        await _finishStopped(state);
        return;
      }

      if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable &&
          resumeAt > 0) {
        await _discardResponse(response);
        state.transferred = 0;
        state.total = null;
        await _perform(state, 0);
        return;
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        await _discardResponse(response);
        throw HttpException(
          'Server returned HTTP ${response.statusCode}',
          uri: uri,
        );
      }

      final isPartial = response.statusCode == HttpStatus.partialContent;
      final canAppend = resumeAt > 0 && isPartial && state.transferred > 0;
      if (!canAppend) {
        state.transferred = 0;
      }

      if (state.fileName == null) {
        state.outputDirectory = await _resolveOutputDirectory(
          state.outputDirectory,
        );
        final desired =
            _fileNameFor(_effectiveUri(uri, response), response.headers);
        state.fileName = _uniqueFileName(
          state.outputDirectory,
          desired,
        );
      }

      final file = File(p.join(state.outputDirectory, state.fileName!));
      await file.parent.create(recursive: true);
      final encoded = response.headers.value(HttpHeaders.contentEncodingHeader);
      state.total = encoded == null || encoded.isEmpty
          ? _totalBytes(response, canAppend ? state.transferred : 0)
          : null;

      _emit(
        state,
        DownloaderEventKind.resolved,
        transferred: state.transferred,
        total: state.total,
      );
      _emitProgress(state, 0);

      final sink = file.openWrite(
        mode: canAppend ? FileMode.append : FileMode.write,
      );
      state.sink = sink;

      final done = Completer<void>();
      state.done = done;
      var lastTick = DateTime.now();
      var bytesSinceTick = 0;
      var lastSpeed = 0.0;

      late StreamSubscription<List<int>> subscription;
      subscription = response.listen(
        (chunk) {
          if (state.cancelled || state.paused) {
            return;
          }
          sink.add(chunk);
          state.transferred += chunk.length;
          bytesSinceTick += chunk.length;
          final now = DateTime.now();
          final elapsedMs = now.difference(lastTick).inMilliseconds;
          if (elapsedMs >= _progressInterval.inMilliseconds) {
            lastSpeed = bytesSinceTick / (elapsedMs / 1000);
            _emitProgress(state, lastSpeed);
            lastTick = now;
            bytesSinceTick = 0;
          }
        },
        onDone: () {
          if (!done.isCompleted) {
            done.complete();
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!done.isCompleted) {
            done.completeError(error, stackTrace);
          }
        },
        cancelOnError: true,
      );
      state.subscription = subscription;

      await done.future;
      await state.closeSink();

      if (state.cancelled) {
        await state.deletePartial();
        _forget(state);
        _releaseReservation(state);
        _emitCancelled(state);
        return;
      }
      if (state.paused) {
        _emit(
          state,
          DownloaderEventKind.paused,
          transferred: state.transferred,
          total: state.total,
        );
        return;
      }

      final total = state.total;
      if (total != null && state.transferred < total) {
        throw HttpException(
          'Connection closed before the download completed',
          uri: uri,
        );
      }

      state.finished = true;
      _forget(state);
      _releaseReservation(state);
      _emit(
        state,
        DownloaderEventKind.completed,
        transferred: state.transferred,
        total: total ?? state.transferred,
      );
    } catch (error) {
      await state.closeSink();
      if (state.cancelled) {
        await state.deletePartial();
        _forget(state);
        _releaseReservation(state);
        _emitCancelled(state);
        return;
      }
      if (state.paused) {
        _emit(
          state,
          DownloaderEventKind.paused,
          transferred: state.transferred,
          total: state.total,
        );
        return;
      }
      await state.deletePartial();
      state.finished = true;
      _forget(state);
      _releaseReservation(state);
      _emit(state, DownloaderEventKind.failed, message: _messageFor(error));
    } finally {
      state.request = null;
      state.subscription = null;
    }
  }

  Future<void> _finishStopped(_DownloadState state) async {
    await state.closeSink();
    if (state.cancelled) {
      await state.deletePartial();
      _forget(state);
      _releaseReservation(state);
      _emitCancelled(state);
      return;
    }
    _emit(
      state,
      DownloaderEventKind.paused,
      transferred: state.transferred,
      total: state.total,
    );
  }

  Future<String> _resolveOutputDirectory(String configured) async {
    if (configured.trim().isNotEmpty) {
      return configured;
    }
    final documents = await getApplicationDocumentsDirectory();
    return p.join(documents.path, 'Downloader');
  }

  Uri _effectiveUri(Uri original, HttpClientResponse response) {
    if (response.redirects.isEmpty) {
      return original;
    }
    final location = response.redirects.last.location;
    return location.isAbsolute ? location : original.resolveUri(location);
  }

  Future<void> _discardResponse(HttpClientResponse response) async {
    try {
      await response.listen(null).cancel();
    } catch (_) {
      // The server may already have closed the connection.
    }
  }

  int? _totalBytes(HttpClientResponse response, int baseBytes) {
    final contentRange = response.headers.value(HttpHeaders.contentRangeHeader);
    if (contentRange != null) {
      final match = RegExp(r'/(\d+)\s*$').firstMatch(contentRange);
      final total = match == null ? null : int.tryParse(match.group(1)!);
      if (total != null) {
        return total;
      }
    }
    if (response.contentLength >= 0) {
      return baseBytes + response.contentLength;
    }
    return null;
  }

  String _fileNameFor(Uri uri, HttpHeaders headers) {
    final disposition = headers.value('content-disposition');
    if (disposition != null) {
      final encoded = RegExp(
        r"filename\*\s*=\s*[^']*'[^']*'([^;]+)",
        caseSensitive: false,
      ).firstMatch(disposition);
      if (encoded != null) {
        final decoded = _tryDecode(encoded.group(1)!.trim());
        if (decoded != null) {
          return _sanitizeFileName(decoded);
        }
      }
      final quoted = RegExp(
        r'filename\s*=\s*"([^"]*)"',
        caseSensitive: false,
      ).firstMatch(disposition);
      if (quoted != null) {
        return _sanitizeFileName(quoted.group(1)!);
      }
      final plain = RegExp(
        r'filename\s*=\s*([^;]+)',
        caseSensitive: false,
      ).firstMatch(disposition);
      if (plain != null) {
        return _sanitizeFileName(plain.group(1)!);
      }
    }

    final lastSegment = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
    final decoded = _tryDecode(lastSegment) ?? lastSegment;
    return _sanitizeFileName(decoded);
  }

  String? _tryDecode(String value) {
    try {
      return Uri.decodeComponent(value);
    } on FormatException {
      return null;
    }
  }

  String _sanitizeFileName(String raw) {
    var name = raw.replaceAll('\\', '/').split('/').last;
    name = name.replaceAll(RegExp(r'[\x00-\x1f<>:"|?*]'), '_').trim();
    name = name.replaceAll(RegExp(r'[. ]+$'), '');
    if (name.isEmpty || name == '.' || name == '..') {
      return 'download';
    }
    return name;
  }

  String _uniqueFileName(String directory, String name) {
    bool taken(String candidate) {
      final path = p.join(directory, candidate);
      return _reservedPaths.contains(path) || File(path).existsSync();
    }

    if (!taken(name)) {
      _reservedPaths.add(p.join(directory, name));
      return name;
    }
    final dot = name.lastIndexOf('.');
    final base = dot > 0 ? name.substring(0, dot) : name;
    final extension = dot > 0 ? name.substring(dot) : '';
    for (var index = 1; index < 10000; index++) {
      final candidate = '$base ($index)$extension';
      if (!taken(candidate)) {
        _reservedPaths.add(p.join(directory, candidate));
        return candidate;
      }
    }
    final fallback =
        '$base (${DateTime.now().microsecondsSinceEpoch})$extension';
    _reservedPaths.add(p.join(directory, fallback));
    return fallback;
  }

  void _forget(_DownloadState state) {
    if (identical(_states[state.taskId], state)) {
      _states.remove(state.taskId);
    }
  }

  void _releaseReservation(_DownloadState state) {
    final name = state.fileName;
    if (name == null || state.reservationReleased) {
      return;
    }
    state.reservationReleased = true;
    _reservedPaths.remove(p.join(state.outputDirectory, name));
  }

  void _emitCancelled(_DownloadState state) {
    if (state.cancelledEmitted) {
      return;
    }
    state.cancelledEmitted = true;
    _emit(state, DownloaderEventKind.cancelled);
  }

  String _messageFor(Object error) {
    if (error is HttpException) {
      return error.message.isEmpty ? 'Download failed' : error.message;
    }
    if (error is SocketException) {
      return 'Network error: ${error.message}';
    }
    if (error is HandshakeException) {
      return 'Secure connection failed: ${error.message}';
    }
    if (error is FormatException) {
      return error.message;
    }
    return 'Download failed: $error';
  }

  void _emitProgress(_DownloadState state, double speed) {
    _emit(
      state,
      DownloaderEventKind.progress,
      transferred: state.transferred,
      total: state.total,
      speed: speed,
    );
  }

  void _emit(
    _DownloadState state,
    DownloaderEventKind kind, {
    int? transferred,
    int? total,
    double? speed,
    String? message,
  }) {
    if (_events.isClosed) {
      return;
    }
    final showName = kind == DownloaderEventKind.resolved ||
        kind == DownloaderEventKind.completed;
    _events.add(
      DownloaderEvent(
        taskId: state.taskId,
        kind: kind,
        title: showName ? state.fileName : null,
        transferredBytes: transferred,
        totalBytes: total,
        speedBytesPerSecond: speed,
        fileName: showName ? state.fileName : null,
        message: message,
      ),
    );
  }
}

class _DownloadState {
  _DownloadState({
    required this.taskId,
    required this.url,
    required this.outputDirectory,
  });

  final String taskId;
  final String url;
  String outputDirectory;
  String? fileName;
  int transferred = 0;
  int? total;
  bool paused = false;
  bool cancelled = false;
  bool cancelledEmitted = false;
  bool reservationReleased = false;
  bool finished = false;
  bool running = false;
  Future<void>? runFuture;
  HttpClientRequest? request;
  StreamSubscription<List<int>>? subscription;
  IOSink? sink;
  Completer<void>? done;

  Future<void> stop() async {
    await subscription?.cancel();
    subscription = null;
    final pending = done;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
    await closeSink();
    request?.abort();
    request = null;
  }

  Future<void> closeSink() async {
    final open = sink;
    sink = null;
    if (open == null) {
      return;
    }
    try {
      await open.close();
    } catch (_) {
      // The sink may already be closed after a cancelled response.
    }
  }

  Future<void> deletePartial() async {
    final name = fileName;
    if (name == null) {
      return;
    }
    try {
      final file = File(p.join(outputDirectory, name));
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // A file we cannot delete must not hide the failed/cancelled event.
    }
  }
}
