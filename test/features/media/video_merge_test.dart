import 'package:file_explorer/features/media/domain/video_merge.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recognizes supported video extensions case-insensitively', () {
    expect(isVideoPath('/clips/a.mp4'), isTrue);
    expect(isVideoPath('/clips/a.MKV'), isTrue);
    expect(isVideoPath('/clips/a.mov'), isTrue);
    expect(isVideoPath('/clips/a.webm'), isTrue);
    expect(isVideoPath('/clips/a.avi'), isTrue);
    expect(isVideoPath('/clips/a.m4v'), isTrue);
    expect(isVideoPath('/clips/a.3gp'), isTrue);
  });

  test('rejects folders and non-video files', () {
    expect(isVideoPath('/clips/photos'), isFalse);
    expect(isVideoPath('/clips/song.mp3'), isFalse);
    expect(isVideoPath('/clips/notes.txt'), isFalse);
  });

  test('builds a timestamped default mp4 name', () {
    expect(
      defaultMergedVideoName(DateTime(2026, 3, 7, 9, 5, 2)),
      'merged_20260307_090502.mp4',
    );
  });

  test('normalizes names to mp4 without dropping other extensions', () {
    expect(normalizeMergedVideoName('  trip  '), 'trip.mp4');
    expect(normalizeMergedVideoName('trip.MP4'), 'trip.MP4');
    expect(normalizeMergedVideoName('trip.mkv'), 'trip.mkv.mp4');
    expect(normalizeMergedVideoName('   '), '');
  });

  test('rejects empty names and path separators', () {
    expect(isValidMergedVideoName(normalizeMergedVideoName('')), isFalse);
    expect(isValidMergedVideoName(normalizeMergedVideoName('..')), isFalse);
    expect(
      isValidMergedVideoName(normalizeMergedVideoName('folder/clip')),
      isFalse,
    );
    expect(
      isValidMergedVideoName(normalizeMergedVideoName(r'folder\clip')),
      isFalse,
    );
    expect(isValidMergedVideoName(normalizeMergedVideoName('clip')), isTrue);
  });
}
