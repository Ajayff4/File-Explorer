import 'package:file_explorer/features/explorer/domain/entities/file_system_entry.dart';
import 'package:path/path.dart' as p;

enum NewFilesPeriod {
  today('Today'),
  yesterday('Yesterday'),
  thisWeek('This week'),
  earlier('Earlier');

  const NewFilesPeriod(this.label);

  final String label;
}

class NewFileActivity {
  const NewFileActivity({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.addedAt,
  });

  final String path;
  final String name;
  final int sizeBytes;
  final DateTime addedAt;

  String get parentPath => p.dirname(path);

  FileSystemEntry get entry => FileSystemEntry(
        name: name,
        path: path,
        type: newFileTypeFromPath(path),
        modifiedAt: addedAt,
        sizeBytes: sizeBytes,
      );
}

class NewFileGroup {
  const NewFileGroup({
    required this.folderPath,
    required this.period,
    required this.items,
  });

  final String folderPath;
  final NewFilesPeriod period;
  final List<NewFileActivity> items;

  String get folderName => p.basename(folderPath);

  DateTime get latestAddedAt => items.first.addedAt;

  String get fileSummary {
    final types = items.map((item) => item.entry.type).toSet();
    if (types.length != 1) return '${items.length} files';

    final type = types.single;
    final label = switch (type) {
      FileSystemEntryType.image => 'image',
      FileSystemEntryType.video => 'video',
      FileSystemEntryType.audio => 'audio file',
      FileSystemEntryType.document => 'document',
      FileSystemEntryType.archive => 'archive',
      FileSystemEntryType.app => 'app',
      _ => 'file',
    };
    final pluralLabel = switch (type) {
      FileSystemEntryType.audio => 'audio files',
      FileSystemEntryType.app => 'apps',
      _ => '${label}s',
    };
    return items.length == 1 ? '1 $label' : '${items.length} $pluralLabel';
  }
}

List<NewFileGroup> groupNewFiles(
  List<NewFileActivity> activities, {
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final sorted = [...activities]
    ..sort((first, second) => second.addedAt.compareTo(first.addedAt));
  final grouped = <String, List<NewFileActivity>>{};

  for (final activity in sorted) {
    final addedAt = activity.addedAt;
    final day = DateTime(addedAt.year, addedAt.month, addedAt.day);
    final key = '${day.toIso8601String()}|${activity.parentPath}';
    grouped.putIfAbsent(key, () => []).add(activity);
  }

  final groups = grouped.values.map((items) {
    final date = items.first.addedAt;
    final daysAgo = DateTime(reference.year, reference.month, reference.day)
        .difference(DateTime(date.year, date.month, date.day))
        .inDays;
    final period = switch (daysAgo) {
      <= 0 => NewFilesPeriod.today,
      1 => NewFilesPeriod.yesterday,
      < 7 => NewFilesPeriod.thisWeek,
      _ => NewFilesPeriod.earlier,
    };
    return NewFileGroup(
      folderPath: items.first.parentPath,
      period: period,
      items: List.unmodifiable(items),
    );
  }).toList()
    ..sort(
        (first, second) => second.latestAddedAt.compareTo(first.latestAddedAt));

  return groups;
}

FileSystemEntryType newFileTypeFromPath(String path) {
  final extension = p.extension(path).toLowerCase();
  return switch (extension) {
    '.jpg' ||
    '.jpeg' ||
    '.png' ||
    '.gif' ||
    '.webp' ||
    '.heic' =>
      FileSystemEntryType.image,
    '.mp4' ||
    '.mkv' ||
    '.mov' ||
    '.webm' ||
    '.avi' =>
      FileSystemEntryType.video,
    '.mp3' ||
    '.flac' ||
    '.wav' ||
    '.m4a' ||
    '.ogg' =>
      FileSystemEntryType.audio,
    '.pdf' ||
    '.doc' ||
    '.docx' ||
    '.txt' ||
    '.md' ||
    '.xls' ||
    '.xlsx' =>
      FileSystemEntryType.document,
    '.zip' ||
    '.tar' ||
    '.tgz' ||
    '.tbz2' ||
    '.txz' ||
    '.gz' ||
    '.bz2' ||
    '.xz' ||
    '.7z' =>
      FileSystemEntryType.archive,
    '.apk' ||
    '.apks' ||
    '.xapk' ||
    '.apkm' ||
    '.aab' =>
      FileSystemEntryType.app,
    _ => FileSystemEntryType.other,
  };
}
