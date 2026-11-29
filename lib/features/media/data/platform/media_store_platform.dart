import 'package:flutter/services.dart';

enum MediaStoreMediaType { image, audio, video, document, archive, app }

class MediaStoreMediaItem {
  const MediaStoreMediaItem({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.modifiedAt,
  });

  final String path;
  final String name;
  final int sizeBytes;
  final DateTime modifiedAt;
}

class MediaStoreNewFile {
  const MediaStoreNewFile({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.addedAt,
  });

  final String path;
  final String name;
  final int sizeBytes;
  final DateTime addedAt;
}

class MediaStorePlatform {
  const MediaStorePlatform({
    MethodChannel channel = const MethodChannel(
      'com.ajayff4.fileexplorer/media_store',
    ),
  }) : _channel = channel;

  final MethodChannel _channel;

  Future<List<MediaStoreMediaItem>> queryMedia(MediaStoreMediaType type) async {
    final result = await _channel.invokeListMethod<Object?>(
      'queryMedia',
      {'type': type.name},
    );
    final rawItems = result ?? const <Object?>[];

    return rawItems
        .whereType<Map<Object?, Object?>>()
        .map(_itemFromMap)
        .where((item) => item.path.isNotEmpty)
        .toList(growable: false);
  }

  /// Queries every indexed file under [rootPath] from MediaStore's Files
  /// collection.
  ///
  /// Same hidden-segment filtering as [queryMedia].
  Future<List<MediaStoreMediaItem>> queryFiles({
    required String rootPath,
  }) async {
    final result = await _channel.invokeListMethod<Object?>(
      'queryFiles',
      {'path': rootPath},
    );
    final rawItems = result ?? const <Object?>[];

    return rawItems
        .whereType<Map<Object?, Object?>>()
        .map(_itemFromMap)
        .where((item) => item.path.isNotEmpty)
        .toList(growable: false);
  }

  /// Returns the newest indexed, visible files across external storage.
  Future<List<MediaStoreNewFile>> queryNewFiles({int limit = 200}) async {
    final result = await _channel.invokeListMethod<Object?>(
      'queryNewFiles',
      {'limit': limit},
    );
    final rawItems = result ?? const <Object?>[];

    return rawItems
        .whereType<Map<Object?, Object?>>()
        .map(
          (map) => MediaStoreNewFile(
            path: map['path']?.toString() ?? '',
            name: map['name']?.toString() ?? '',
            sizeBytes: _intFrom(map['sizeBytes']),
            addedAt: DateTime.fromMillisecondsSinceEpoch(
              _intFrom(map['addedAtMs']),
            ),
          ),
        )
        .where((item) => item.path.isNotEmpty)
        .toList(growable: false);
  }

  MediaStoreMediaItem _itemFromMap(Map<Object?, Object?> map) {
    return MediaStoreMediaItem(
      path: map['path']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      sizeBytes: _intFrom(map['sizeBytes']),
      modifiedAt: DateTime.fromMillisecondsSinceEpoch(
        _intFrom(map['modifiedAtMs']),
      ),
    );
  }

  /// Counts media items of [type] inside [rootPath] and its subfolders.
  ///
  /// Matches [queryMedia]'s hidden-segment filtering so counts agree with the
  /// category views. Throws on failure so callers can fall back to the walker.
  Future<int> countMedia(
    MediaStoreMediaType type, {
    required String rootPath,
  }) async {
    final result = await _channel.invokeMethod<int>('countMedia', {
      'type': type.name,
      'path': rootPath,
    });
    return result ?? 0;
  }

  /// Asks the OS media scanner to index (or prune) the given [paths].
  ///
  /// Scan newly created files so they appear in MediaStore-backed views
  /// immediately; scanning paths that no longer exist prunes stale rows.
  Future<void> scanFiles(List<String> paths) async {
    if (paths.isEmpty) {
      return;
    }
    // Native now replies with the completed-callback count; discarded here.
    await _channel.invokeMethod<int>('scanFiles', {'paths': paths});
  }

  /// Repairs the OS index for a whole volume before re-querying.
  ///
  /// Files written behind MediaStore's back (e.g. another app's decrypt
  /// restoring files directly) have no index rows, so category views miss
  /// their folders and plain re-queries change nothing. Scanning the root
  /// lets the OS walker pick them up; directory paths recurse. Returns the
  /// number of completed scan callbacks.
  Future<int> rescanVolume(String rootPath) async {
    final result = await _channel.invokeMethod<int>(
      'scanFiles',
      {
        'paths': [rootPath],
      },
    );
    return result ?? 0;
  }

  int _intFrom(Object? value) {
    return switch (value) {
      int() => value,
      num() => value.toInt(),
      String() => int.tryParse(value) ?? 0,
      _ => 0,
    };
  }
}
