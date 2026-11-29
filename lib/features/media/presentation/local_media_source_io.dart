import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

VideoPlayerController? _activeMediaController;
String? _activeMediaPath;

class ActiveLocalMediaNotifier extends ChangeNotifier {
  void mediaChanged() => notifyListeners();
}

void _activeMediaStateChanged() {
  activeLocalMediaNotifier.mediaChanged();
}

final activeLocalMediaNotifier = ActiveLocalMediaNotifier();

VideoPlayerController? activeLocalMediaController() => _activeMediaController;
String? activeLocalMediaPath() => _activeMediaPath;

Future<void> closeActiveLocalMedia() async {
  final controller = _activeMediaController;
  if (controller == null) return;

  await controller.pause();
  controller.removeListener(_activeMediaStateChanged);
  await controller.dispose();
  _activeMediaController = null;
  _activeMediaPath = null;
  activeLocalMediaNotifier.mediaChanged();
}

Widget localImageForPath({
  required String path,
  BoxFit fit = BoxFit.contain,
  double? width,
  double? height,
  required ImageErrorWidgetBuilder errorBuilder,
}) {
  return Image.file(
    File(path),
    fit: fit,
    width: width,
    height: height,
    errorBuilder: errorBuilder,
  );
}

VideoPlayerController? localMediaControllerForPath(String path) {
  if (_activeMediaController != null && _activeMediaPath == path) {
    activeLocalMediaNotifier.mediaChanged();
    return _activeMediaController;
  }

  if (_activeMediaController != null) {
    _activeMediaController!.removeListener(_activeMediaStateChanged);
    _activeMediaController!.dispose();
  }

  final controller = VideoPlayerController.file(
    File(path),
    videoPlayerOptions: VideoPlayerOptions(
      allowBackgroundPlayback: true,
    ),
  );
  _activeMediaController = controller;
  _activeMediaPath = path;
  controller.addListener(_activeMediaStateChanged);
  activeLocalMediaNotifier.mediaChanged();
  return controller;
}
