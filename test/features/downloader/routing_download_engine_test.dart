import 'dart:async';

import 'package:file_explorer/features/downloader/data/repositories/fake_download_engine.dart';
import 'package:file_explorer/features/downloader/data/repositories/routing_download_engine.dart';
import 'package:file_explorer/features/downloader/domain/entities/download_task.dart';
import 'package:file_explorer/features/downloader/domain/repositories/direct_download_engine.dart';
import 'package:file_explorer/features/downloader/domain/repositories/download_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('routes direct file tasks to the HTTP engine', () async {
    final direct = _FakeDirectEngine();
    final media = FakeDownloadEngine();
    final router = RoutingDownloadEngine(direct: direct, media: media);

    await router.start(
      taskId: 'file-1',
      url: 'https://example.com/file.zip',
      mediaType: DownloadMediaType.file,
      outputDirectory: '/tmp',
    );

    expect(direct.startedTaskIds, ['file-1']);
    expect(media.startedTaskIds, isEmpty);
  });

  test('routes media tasks to the yt-dlp engine', () async {
    final direct = _FakeDirectEngine();
    final media = FakeDownloadEngine();
    final router = RoutingDownloadEngine(direct: direct, media: media);

    await router.start(
      taskId: 'media-1',
      url: 'https://example.com/video',
      mediaType: DownloadMediaType.video,
      outputDirectory: '/tmp',
    );

    expect(media.startedTaskIds, ['media-1']);
    expect(direct.startedTaskIds, isEmpty);
  });

  test('fails media tasks when no media engine is compiled in', () async {
    final router = RoutingDownloadEngine(direct: _FakeDirectEngine());

    await expectLater(
      router.start(
        taskId: 'media-2',
        url: 'https://example.com/video',
        mediaType: DownloadMediaType.audio,
        outputDirectory: '/tmp',
      ),
      throwsStateError,
    );
  });

  test('forwards events from both engines', () async {
    final direct = _FakeDirectEngine();
    final media = FakeDownloadEngine();
    final router = RoutingDownloadEngine(direct: direct, media: media);
    final directEvent = router.events().firstWhere(
          (event) =>
              event.taskId == 'file-2' &&
              event.kind == DownloaderEventKind.completed,
        );

    direct.complete('file-2');

    expect((await directEvent).taskId, 'file-2');
  });

  test('keeps cookies and resolve available through the media engine',
      () async {
    final media = FakeDownloadEngine();
    final router = RoutingDownloadEngine(
      direct: _FakeDirectEngine(),
      media: media,
    );

    await router.importCookies('cookie-data');
    expect(await router.hasCookies(), isTrue);
    expect(
      (await router.resolve(
        url: 'https://example.com/video',
        mediaType: DownloadMediaType.video,
      ))
          .title,
      startsWith('Fake'),
    );

    await router.clearCookies();
    expect(await router.hasCookies(), isFalse);
  });
}

class _FakeDirectEngine implements DirectDownloadEngine {
  final StreamController<DownloaderEvent> _events =
      StreamController<DownloaderEvent>.broadcast();
  final List<String> startedTaskIds = [];

  @override
  Stream<DownloaderEvent> events() => _events.stream;

  @override
  Future<void> start({
    required String taskId,
    required String url,
    required String outputDirectory,
  }) async {
    startedTaskIds.add(taskId);
  }

  @override
  Future<void> cancel(String taskId) async {}

  @override
  Future<void> pause(String taskId) async {}

  @override
  Future<void> resume(String taskId) async {}

  void complete(String taskId) {
    _events.add(
      DownloaderEvent(
        taskId: taskId,
        kind: DownloaderEventKind.completed,
      ),
    );
  }
}
