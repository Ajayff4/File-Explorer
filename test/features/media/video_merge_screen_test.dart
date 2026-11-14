import 'dart:io';

import 'package:file_explorer/features/media/presentation/video_merge_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;
  late File first;
  late File second;
  late File only;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('video_merge_');
    first = File('${directory.path}/first.mp4');
    second = File('${directory.path}/second.mp4');
    only = File('${directory.path}/only.mp4');
    await first.writeAsBytes([1, 2, 3]);
    await second.writeAsBytes([4, 5, 6, 7]);
    await only.writeAsBytes([1]);
  });

  tearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  testWidgets('renders selected clips in order with a queue action',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: VideoMergeScreen(
            initialPaths: [first.path, second.path],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Merge videos'), findsOneWidget);
    expect(find.text('2 clips'), findsOneWidget);
    expect(find.text('first.mp4'), findsOneWidget);
    expect(find.text('second.mp4'), findsOneWidget);
    expect(find.text('Queue merge'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('explains when fewer than two videos are supplied',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: VideoMergeScreen(initialPaths: [only.path]),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('Select at least two video files to merge.'),
      findsOneWidget,
    );
    final queueButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Queue merge'),
    );
    expect(queueButton.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
}
