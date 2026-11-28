import 'dart:convert';
import 'dart:io';

import 'package:file_explorer/features/downloader/data/repositories/http_direct_download_engine.dart';
import 'package:file_explorer/features/downloader/domain/repositories/download_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late HttpServer server;
  late Directory tempDir;
  late HttpDirectDownloadEngine engine;
  late Future<void> Function(HttpRequest request) handler;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('direct-download-test');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    engine = HttpDirectDownloadEngine(
      progressInterval: const Duration(milliseconds: 5),
    );
    server.listen((request) async {
      try {
        await handler(request);
      } catch (_) {
        // A cancelled client may close the connection mid-write.
      }
    });
  });

  tearDown(() async {
    await engine.dispose();
    await server.close(force: true);
    await tempDir.delete(recursive: true);
  });

  test('downloads a direct URL and reports completion', () async {
    final payload = utf8.encode('hello direct download');
    handler = (request) async {
      request.response.contentLength = payload.length;
      request.response.add(payload);
      await request.response.close();
    };

    final completed = engine.events().firstWhere(
          (event) => event.kind == DownloaderEventKind.completed,
        );
    await engine.start(
      taskId: 'direct-1',
      url: 'http://127.0.0.1:${server.port}/files/data.bin',
      outputDirectory: tempDir.path,
    );
    final event = await completed;

    expect(event.fileName, 'data.bin');
    expect(event.transferredBytes, payload.length);
    expect(event.totalBytes, payload.length);
    final file = File(p.join(tempDir.path, 'data.bin'));
    expect(await file.readAsBytes(), payload);
  });

  test('uses the Content-Disposition filename when present', () async {
    final payload = utf8.encode('pdf bytes');
    handler = (request) async {
      request.response.headers.set(
        'content-disposition',
        'attachment; filename="report.pdf"',
      );
      request.response.contentLength = payload.length;
      request.response.add(payload);
      await request.response.close();
    };

    final completed = engine.events().firstWhere(
          (event) => event.kind == DownloaderEventKind.completed,
        );
    await engine.start(
      taskId: 'direct-2',
      url: 'http://127.0.0.1:${server.port}/download',
      outputDirectory: tempDir.path,
    );

    expect((await completed).fileName, 'report.pdf');
    expect(
      await File(p.join(tempDir.path, 'report.pdf')).readAsBytes(),
      payload,
    );
  });

  test('decodes RFC 5987 filenames', () async {
    handler = (request) async {
      request.response.headers.set(
        'content-disposition',
        "attachment; filename*=UTF-8''my%20report.pdf",
      );
      request.response.contentLength = 0;
      await request.response.close();
    };

    final completed = engine.events().firstWhere(
          (event) => event.kind == DownloaderEventKind.completed,
        );
    await engine.start(
      taskId: 'direct-encoded',
      url: 'http://127.0.0.1:${server.port}/download',
      outputDirectory: tempDir.path,
    );

    expect((await completed).fileName, 'my report.pdf');
  });

  test('uses the redirected path when no filename header is sent', () async {
    final payload = utf8.encode('redirected');
    handler = (request) async {
      if (request.uri.path == '/start') {
        request.response.statusCode = HttpStatus.found;
        request.response.headers.set(
          HttpHeaders.locationHeader,
          '/final/report.bin',
        );
        await request.response.close();
        return;
      }
      request.response.contentLength = payload.length;
      request.response.add(payload);
      await request.response.close();
    };

    final completed = engine.events().firstWhere(
          (event) => event.kind == DownloaderEventKind.completed,
        );
    await engine.start(
      taskId: 'direct-redirect',
      url: 'http://127.0.0.1:${server.port}/start',
      outputDirectory: tempDir.path,
    );

    expect((await completed).fileName, 'report.bin');
  });

  test('gives concurrent same-name downloads unique files', () async {
    final payload = utf8.encode('same name');
    handler = (request) async {
      request.response.contentLength = payload.length;
      request.response.add(payload);
      await request.response.close();
    };

    final firstDone = engine.events().firstWhere(
          (event) =>
              event.taskId == 'same-1' &&
              event.kind == DownloaderEventKind.completed,
        );
    final secondDone = engine.events().firstWhere(
          (event) =>
              event.taskId == 'same-2' &&
              event.kind == DownloaderEventKind.completed,
        );
    await Future.wait([
      engine.start(
        taskId: 'same-1',
        url: 'http://127.0.0.1:${server.port}/a/report.bin',
        outputDirectory: tempDir.path,
      ),
      engine.start(
        taskId: 'same-2',
        url: 'http://127.0.0.1:${server.port}/b/report.bin',
        outputDirectory: tempDir.path,
      ),
    ]);
    await firstDone;
    await secondDone;

    final names = tempDir
        .listSync()
        .whereType<File>()
        .map((file) => p.basename(file.path))
        .toSet();
    expect(names, {'report.bin', 'report (1).bin'});
  });

  test('reports an HTTP failure and removes the partial file', () async {
    handler = (request) async {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    };

    final failed = engine.events().firstWhere(
          (event) => event.kind == DownloaderEventKind.failed,
        );
    await engine.start(
      taskId: 'direct-3',
      url: 'http://127.0.0.1:${server.port}/missing.bin',
      outputDirectory: tempDir.path,
    );
    final event = await failed;

    expect(event.message, contains('404'));
    expect(tempDir.listSync(), isEmpty);
  });

  test('rejects non-http links without touching the network', () async {
    handler = (request) async {
      request.response.statusCode = HttpStatus.internalServerError;
      await request.response.close();
    };

    final failed = engine.events().firstWhere(
          (event) => event.kind == DownloaderEventKind.failed,
        );
    await engine.start(
      taskId: 'direct-4',
      url: 'ftp://example.com/file.zip',
      outputDirectory: tempDir.path,
    );

    expect((await failed).message, contains('http'));
    expect(tempDir.listSync(), isEmpty);
  });

  test('cancels an in-flight download and deletes the partial file', () async {
    final payload = List<int>.generate(64 * 1024, (index) => index % 251);
    handler = (request) async {
      request.response.contentLength = payload.length;
      for (var offset = 0; offset < payload.length; offset += 1024) {
        request.response.add(
          payload.sublist(offset, (offset + 1024).clamp(0, payload.length)),
        );
        await request.response.flush();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      await request.response.close();
    };

    final progress = engine.events().firstWhere(
          (event) =>
              event.kind == DownloaderEventKind.progress &&
              (event.transferredBytes ?? 0) > 0,
        );
    final cancelled = engine.events().firstWhere(
          (event) => event.kind == DownloaderEventKind.cancelled,
        );
    final run = engine.start(
      taskId: 'direct-5',
      url: 'http://127.0.0.1:${server.port}/slow.bin',
      outputDirectory: tempDir.path,
    );

    await progress;
    await engine.cancel('direct-5');
    await run;
    await cancelled;

    expect(File(p.join(tempDir.path, 'slow.bin')).existsSync(), isFalse);
  });

  test('pauses and resumes with a byte range without duplicating data',
      () async {
    final payload = List<int>.generate(128 * 1024, (index) => index % 251);
    handler = (request) async {
      final range = request.headers.value(HttpHeaders.rangeHeader);
      final match =
          range == null ? null : RegExp(r'bytes=(\d+)-').firstMatch(range);
      final start = match == null ? 0 : int.parse(match.group(1)!);
      request.response.statusCode =
          start > 0 ? HttpStatus.partialContent : HttpStatus.ok;
      if (start > 0) {
        request.response.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-${payload.length - 1}/${payload.length}',
        );
      }
      request.response.contentLength = payload.length - start;
      for (var offset = start; offset < payload.length; offset += 2048) {
        request.response.add(
          payload.sublist(offset, (offset + 2048).clamp(0, payload.length)),
        );
        await request.response.flush();
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await request.response.close();
    };

    final progress = engine.events().firstWhere(
          (event) =>
              event.kind == DownloaderEventKind.progress &&
              (event.transferredBytes ?? 0) > 0,
        );
    final paused = engine.events().firstWhere(
          (event) => event.kind == DownloaderEventKind.paused,
        );
    final completed = engine.events().firstWhere(
          (event) => event.kind == DownloaderEventKind.completed,
        );
    final run = engine.start(
      taskId: 'direct-6',
      url: 'http://127.0.0.1:${server.port}/resume.bin',
      outputDirectory: tempDir.path,
    );

    await progress;
    await engine.pause('direct-6');
    await run;
    final pausedEvent = await paused;
    expect(pausedEvent.transferredBytes, greaterThan(0));

    await engine.resume('direct-6');
    final completedEvent = await completed;

    expect(completedEvent.totalBytes, payload.length);
    expect(
      await File(p.join(tempDir.path, 'resume.bin')).readAsBytes(),
      payload,
    );
  });
}
