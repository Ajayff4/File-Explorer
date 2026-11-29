import 'package:file_explorer/features/explorer/domain/entities/file_system_entry.dart';
import 'package:file_explorer/features/new_files/domain/entities/new_file_activity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('groups newest files by date and source folder', () {
    final now = DateTime(2026, 11, 29, 12);
    final groups = groupNewFiles(
      [
        NewFileActivity(
          path: '/storage/emulated/0/Camera/older.jpg',
          name: 'older.jpg',
          sizeBytes: 10,
          addedAt: now.subtract(const Duration(hours: 2)),
        ),
        NewFileActivity(
          path: '/storage/emulated/0/Download/report.pdf',
          name: 'report.pdf',
          sizeBytes: 20,
          addedAt: now.subtract(const Duration(minutes: 40)),
        ),
        NewFileActivity(
          path: '/storage/emulated/0/Camera/new.jpg',
          name: 'new.jpg',
          sizeBytes: 30,
          addedAt: now.subtract(const Duration(minutes: 10)),
        ),
        NewFileActivity(
          path: '/storage/emulated/0/Camera/newer.png',
          name: 'newer.png',
          sizeBytes: 40,
          addedAt: now.subtract(const Duration(minutes: 5)),
        ),
      ],
      now: now,
    );

    expect(groups, hasLength(2));
    expect(groups.first.folderPath, '/storage/emulated/0/Camera');
    expect(groups.first.items, hasLength(3));
    expect(groups.first.fileSummary, '3 images');
    expect(groups.first.period, NewFilesPeriod.today);
    expect(groups.last.folderPath, '/storage/emulated/0/Download');
    expect(groups.last.fileSummary, '1 document');
  });

  test('classifies files by extension for their thumbnails', () {
    expect(
      newFileTypeFromPath('/storage/emulated/0/DCIM/photo.webp'),
      FileSystemEntryType.image,
    );
    expect(
      newFileTypeFromPath('/storage/emulated/0/Download/archive.7z'),
      FileSystemEntryType.archive,
    );
  });
}
