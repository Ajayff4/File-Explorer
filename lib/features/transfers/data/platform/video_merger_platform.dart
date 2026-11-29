import 'dart:async';

import 'package:flutter/services.dart';

class VideoMergeProgress {
  const VideoMergeProgress({
    required this.taskId,
    this.fraction,
    this.message,
    this.currentPath,
  });

  final String taskId;
  final double? fraction;
  final String? message;
  final String? currentPath;
}

class VideoMergeResult {
  const VideoMergeResult({
    required this.outputPath,
    required this.reEncoded,
  });

  final String outputPath;
  final bool reEncoded;
}

class VideoMergeException implements Exception {
  const VideoMergeException(this.message, {this.code = 'merge_failed'});

  final String message;
  final String code;

  @override
  String toString() => message;
}

class VideoMergeCancelledException extends VideoMergeException {
  const VideoMergeCancelledException()
      : super('Merge cancelled', code: 'cancelled');
}

/// Android bridge for the native lossless muxer plus the universal-flavor
/// FFmpeg fallback. Progress is streamed on a single EventChannel and tagged
/// with the task id so concurrent merges can share it.
class VideoMergerPlatform {
  const VideoMergerPlatform({
    MethodChannel methodChannel = const MethodChannel(
      'com.ajayff4.fileexplorer/video_merger',
    ),
    EventChannel eventChannel = const EventChannel(
      'com.ajayff4.fileexplorer/video_merger/events',
    ),
  })  : _methodChannel = methodChannel,
        _eventChannel = eventChannel;

  static final Map<EventChannel, Stream<VideoMergeProgress>> _eventStreams = {};

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  Stream<VideoMergeProgress> get events {
    return _eventStreams.putIfAbsent(
      _eventChannel,
      () => _eventChannel.receiveBroadcastStream().map(_progressFromEvent),
    );
  }

  static VideoMergeProgress _progressFromEvent(Object? raw) {
    final payload = raw is Map
        ? Map<Object?, Object?>.from(raw)
        : const <Object?, Object?>{};
    final fraction = payload['fraction'];
    return VideoMergeProgress(
      taskId: payload['id']?.toString() ?? '',
      fraction: fraction is num ? fraction.toDouble() : null,
      message: payload['message']?.toString(),
      currentPath: payload['currentPath']?.toString(),
    );
  }

  Future<VideoMergeResult> merge({
    required String taskId,
    required List<String> sourcePaths,
    required String outputPath,
    required void Function(VideoMergeProgress progress) onProgress,
    bool allowReencodeFallback = true,
    String outputFormat = 'mp4',
  }) async {
    final subscription = events.listen((progress) {
      if (progress.taskId == taskId) {
        onProgress(progress);
      }
    });

    try {
      final response = await _methodChannel.invokeMapMethod<Object?, Object?>(
            'merge',
            {
              'id': taskId,
              'sourcePaths': sourcePaths,
              'outputPath': outputPath,
              'allowReencodeFallback': allowReencodeFallback,
              'outputFormat': outputFormat,
            },
          ) ??
          const <Object?, Object?>{};
      return VideoMergeResult(
        outputPath: response['outputPath']?.toString() ?? outputPath,
        reEncoded: response['reEncoded'] == true,
      );
    } on PlatformException catch (error) {
      if (error.code == 'cancelled') {
        throw const VideoMergeCancelledException();
      }
      throw VideoMergeException(
        error.message ?? 'Could not merge the selected videos',
        code: error.code,
      );
    } on MissingPluginException {
      throw const VideoMergeException(
        'Video merging is available on Android only',
        code: 'unavailable',
      );
    } finally {
      await subscription.cancel();
    }
  }

  Future<bool> cancel(String taskId) async {
    try {
      return await _methodChannel.invokeMethod<bool>(
            'cancel',
            {'id': taskId},
          ) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
