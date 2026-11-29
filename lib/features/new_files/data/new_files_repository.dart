import 'package:file_explorer/features/media/data/platform/media_store_platform.dart';
import 'package:file_explorer/features/new_files/domain/entities/new_file_activity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final newFilesRepositoryProvider = Provider<NewFilesRepository>((ref) {
  return NewFilesRepository(const MediaStorePlatform());
});

class NewFilesRepository {
  const NewFilesRepository(this._platform);

  final MediaStorePlatform _platform;

  Future<List<NewFileActivity>> loadNewFiles() async {
    final files = await _platform.queryNewFiles();
    return [
      for (final file in files)
        NewFileActivity(
          path: file.path,
          name: file.name,
          sizeBytes: file.sizeBytes,
          addedAt: file.addedAt,
        ),
    ];
  }
}
