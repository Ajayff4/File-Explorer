import 'package:path/path.dart' as p;

const _videoExtensions = {
  '.mp4',
  '.mkv',
  '.mov',
  '.webm',
  '.avi',
  '.m4v',
  '.3gp',
};

bool isVideoPath(String path) {
  return _videoExtensions.contains(p.extension(path).toLowerCase());
}

String defaultMergedVideoName(DateTime now) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'merged_${now.year}${two(now.month)}${two(now.day)}_'
      '${two(now.hour)}${two(now.minute)}${two(now.second)}.mp4';
}

String normalizeMergedVideoName(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty || trimmed == '.' || trimmed == '..') {
    return '';
  }
  if (trimmed.toLowerCase().endsWith('.mp4')) {
    return trimmed;
  }
  return '$trimmed.mp4';
}

bool isValidMergedVideoName(String name) {
  return name.isNotEmpty &&
      name != '.' &&
      name != '..' &&
      !name.contains('/') &&
      !name.contains('\\');
}
