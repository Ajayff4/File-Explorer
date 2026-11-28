import 'dart:io';

import 'package:file_explorer/features/downloader/data/repositories/fake_download_engine.dart';
import 'package:file_explorer/features/downloader/data/repositories/http_direct_download_engine.dart';
import 'package:file_explorer/features/downloader/data/repositories/platform_media_download_engine.dart';
import 'package:file_explorer/features/downloader/data/repositories/routing_download_engine.dart';
import 'package:file_explorer/features/downloader/domain/repositories/download_engine.dart';
import 'package:file_explorer/shared/config/flavor_config.dart';

DownloadEngine createDownloadEngine() {
  if (!Platform.isAndroid) {
    return FakeDownloadEngine();
  }
  return RoutingDownloadEngine(
    direct: HttpDirectDownloadEngine(),
    media: enableMediaDownloader ? PlatformMediaDownloadEngine() : null,
  );
}
