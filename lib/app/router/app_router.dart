import 'package:file_explorer/features/explorer/domain/entities/file_system_entry.dart';
import 'package:file_explorer/features/explorer/presentation/controllers/explorer_controller.dart';
import 'package:file_explorer/features/explorer/presentation/explorer_screen.dart';
import 'package:file_explorer/features/explorer/presentation/widgets/selection_bottom_bar.dart';
import 'package:file_explorer/features/ftp/domain/entities/ftp_connection.dart';
import 'package:file_explorer/features/ftp/presentation/ftp_browser_screen.dart';
import 'package:file_explorer/features/ftp/presentation/ftp_screen.dart';
import 'package:file_explorer/features/home/presentation/core_features_screen.dart';
import 'package:file_explorer/features/home/presentation/home_screen.dart';
import 'package:file_explorer/features/media/presentation/media_folder_screen.dart';
import 'package:file_explorer/features/media/presentation/media_library_screen.dart';
import 'package:file_explorer/features/media/presentation/media_viewer_screen.dart';
import 'package:file_explorer/features/media/presentation/text_file_viewer_screen.dart';
import 'package:file_explorer/features/media/presentation/video_merge_screen.dart';
import 'package:file_explorer/features/new_files/presentation/new_files_screen.dart';
import 'package:file_explorer/features/nearby_sharing/presentation/nearby_share_screen.dart';
import 'package:file_explorer/features/search/presentation/search_screen.dart';
import 'package:file_explorer/features/analyzer/presentation/storage_analyzer_screen.dart';
import 'package:file_explorer/features/app_manager/presentation/app_manager_screen.dart';
import 'package:file_explorer/features/recycle_bin/presentation/recycle_bin_screen.dart';
import 'package:file_explorer/features/encryption/presentation/encryptor_screen.dart';
import 'package:file_explorer/features/qr_scanner/presentation/qr_scanner_screen.dart';
import 'package:file_explorer/features/settings/presentation/settings_screen.dart';
import 'package:file_explorer/features/encryption/presentation/vault_lock_gate.dart';
import 'package:file_explorer/app/window/window_manager.dart';
import 'package:file_explorer/app/theme/glass.dart';
import 'package:file_explorer/features/explorer/presentation/explorer_view_mode.dart';
import 'package:file_explorer/features/transfers/presentation/controllers/transfer_controller.dart';
import 'package:file_explorer/features/transfers/presentation/transfer_manager_screen.dart';
import 'package:file_explorer/features/archive/presentation/archive_file_preview_screen.dart';
import 'package:file_explorer/features/documents/presentation/epub_viewer_screen.dart';
import 'package:file_explorer/features/documents/presentation/pdf_viewer_screen.dart';
import 'package:file_explorer/features/archive/presentation/archive_viewer_screen.dart';
import 'package:file_explorer/features/media/presentation/local_media_source_stub.dart'
    if (dart.library.io) 'package:file_explorer/features/media/presentation/local_media_source_io.dart';
import 'package:path/path.dart' as p;
import 'package:video_player/video_player.dart';
import 'package:file_explorer/features/downloader/presentation/download_browse_screen.dart';
import 'package:file_explorer/features/downloader/presentation/downloader_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Redirects non-app routes to [AppRoutes.home].
///
/// When the app is launched via "Open with" / a share intent (ACTION_VIEW /
/// ACTION_SEND with a `content://` or `file://` URI), Android hands that URI to
/// Flutter as the initial route. It is not a navigation route — the file is
/// actually opened by [IncomingIntentHandler] through the incoming-intent
/// MethodChannel — so we must not try to navigate to it. Redirect such URIs to
/// home; the channel push then opens the viewer on top.
String? appRouteRedirect(BuildContext context, GoRouterState state) {
  final scheme = state.uri.scheme;
  if (scheme == 'content' || scheme == 'file') {
    return AppRoutes.home;
  }
  return null;
}

/// Root router provider (used by tests). The running app uses [WindowHost]
/// which builds its own per-window routers via [buildAppRoutes].
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: buildAppRoutes(),
    redirect: appRouteRedirect,
  );
});

List<RouteBase> buildAppRoutes() {
  return [
    ShellRoute(
      builder: (context, state, child) {
        return AppShell(location: state.uri.path, child: child);
      },
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: AppRoutes.coreFeatures,
          builder: (context, state) => const CoreFeaturesScreen(),
        ),
        GoRoute(
          path: AppRoutes.explorer,
          builder: (context, state) => const ExplorerScreen(),
        ),
        GoRoute(
          path: AppRoutes.search,
          builder: (context, state) => const SearchScreen(),
        ),
        GoRoute(
          path: AppRoutes.mediaLibrary,
          builder: (context, state) => MediaLibraryScreen(
            kind: MediaLibraryKind.fromRouteSegment(
              state.pathParameters['kind'],
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.mediaFolder,
          builder: (context, state) {
            final extra = state.extra;
            final kind = MediaLibraryKind.fromRouteSegment(
              state.pathParameters['kind'],
            );
            final folderPath = extra is String ? extra : '/';
            return MediaFolderScreen(
              folderPath: folderPath,
              kind: kind,
            );
          },
        ),
        GoRoute(
          path: AppRoutes.transfers,
          builder: (context, state) => const TransferManagerScreen(),
        ),
        GoRoute(
          path: '/downloader',
          builder: (context, state) => const DownloaderScreen(),
        ),
        GoRoute(
          path: AppRoutes.analyzer,
          builder: (context, state) {
            final extra = state.extra;
            final rootPath = extra is String && extra.isNotEmpty ? extra : '/';
            return StorageAnalyzerScreen(rootPath: rootPath);
          },
        ),
        GoRoute(
          path: AppRoutes.recycleBin,
          builder: (context, state) {
            final extra = state.extra;
            final rootPath = extra is String && extra.isNotEmpty ? extra : '/';
            return RecycleBinScreen(rootPath: rootPath);
          },
        ),
        GoRoute(
          path: AppRoutes.encryptor,
          builder: (context, state) => const VaultLockGate(
            child: EncryptorScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.newFiles,
          builder: (context, state) => const NewFilesScreen(),
        ),
        GoRoute(
          path: AppRoutes.qrScanner,
          builder: (context, state) => const QrScannerScreen(),
        ),
        GoRoute(
          path: AppRoutes.settings,
          builder: (context, state) => const SettingsScreen(),
        ),
        GoRoute(
          path: AppRoutes.nearbyShare,
          builder: (context, state) {
            final extra = state.extra;
            final paths = extra is List<String> ? extra : const <String>[];
            return NearbyShareScreen(initialPaths: paths);
          },
        ),
        GoRoute(
          path: AppRoutes.ftp,
          builder: (context, state) => const FtpScreen(),
        ),
        GoRoute(
          path: AppRoutes.ftpBrowser,
          builder: (context, state) {
            final extra = state.extra;
            final id = state.pathParameters['id'];
            if (extra is FtpConnection && (id == null || extra.id == id)) {
              return FtpBrowserScreen(
                connectionId: extra.id,
                initialConnection: extra,
              );
            }
            if (id != null) {
              return FtpBrowserScreen(connectionId: id);
            }
            return const FtpScreen();
          },
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.mediaViewer,
      builder: (context, state) {
        final extra = state.extra;
        if (extra is FileSystemEntry) {
          return MediaViewerScreen(entry: extra);
        }
        if (extra is MediaViewerSession) {
          return MediaViewerScreen(session: extra);
        }
        return const MissingMediaViewerScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.appManager,
      builder: (context, state) => const AppManagerScreen(),
    ),
    GoRoute(
      path: AppRoutes.videoMerge,
      builder: (context, state) {
        final extra = state.extra;
        final paths = extra is List<String> ? extra : const <String>[];
        return VideoMergeScreen(initialPaths: paths);
      },
    ),
    GoRoute(
      path: AppRoutes.textViewer,
      builder: (context, state) {
        final extra = state.extra;
        if (extra is FileSystemEntry) {
          return TextFileViewerScreen(entry: extra);
        }
        return const MissingMediaViewerScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.pdfViewer,
      builder: (context, state) {
        final extra = state.extra;
        if (extra is FileSystemEntry) {
          return PdfViewerScreen(entry: extra);
        }
        return const MissingMediaViewerScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.epubViewer,
      builder: (context, state) {
        final extra = state.extra;
        if (extra is FileSystemEntry) {
          return EpubViewerScreen(entry: extra);
        }
        return const MissingMediaViewerScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.archiveViewer,
      builder: (context, state) {
        final extra = state.extra;
        if (extra is FileSystemEntry) {
          return ArchiveViewerScreen(
            archivePath: extra.path,
            archiveName: extra.name,
          );
        }
        return const MissingMediaViewerScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.archiveFilePreview,
      builder: (context, state) {
        final extra = state.extra;
        if (extra is ArchiveFilePreviewSession) {
          return ArchiveFilePreviewScreen(
            archivePath: extra.archivePath,
            entry: extra.entry,
          );
        }
        return const MissingMediaViewerScreen();
      },
    ),
    GoRoute(
      path: '/downloader/browse',
      builder: (context, state) {
        final extra = state.extra;
        if (extra is String && extra.isNotEmpty) {
          return DownloadBrowseScreen(startPath: extra);
        }
        return const DownloaderScreen();
      },
    ),
  ];
}

class AppRoutes {
  const AppRoutes._();

  static const home = '/';
  static const coreFeatures = '/features';
  static const explorer = '/explorer';
  static const search = '/search';
  static const mediaLibrary = '/media/:kind';
  static const mediaFolder = '/media/:kind/folder';
  static const mediaViewer = '/preview';
  static const videoMerge = '/merge-videos';
  static const appManager = '/app-manager';
  static const textViewer = '/text-preview';
  static const pdfViewer = '/pdf-viewer';
  static const epubViewer = '/epub-viewer';
  static const archiveViewer = '/zip-viewer';
  static const archiveFilePreview = '/zip-preview';
  static const transfers = '/transfers';
  static const settings = '/settings';
  static const analyzer = '/analyzer';
  static const recycleBin = '/recycle-bin';
  static const encryptor = '/encryptor';
  static const newFiles = '/new-files';
  static const qrScanner = '/qr-scanner';
  static const nearbyShare = '/nearby';
  static const ftp = '/ftp';
  static const ftpBrowser = '/ftp/browse/:id';

  static String ftpBrowse(String id) => '/ftp/browse/$id';

  static String media(MediaLibraryKind kind) {
    return '/media/${kind.routeSegment}';
  }
}

class AppShell extends ConsumerWidget {
  const AppShell({
    required this.location,
    required this.child,
    super.key,
  });

  final String location;
  final Widget child;

  /// Every route renders over the shared ambient backdrop (scaffolds are
  /// transparent) so frosted surfaces have something to refract.
  Widget _glassBody(Widget content) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(child: GlassAmbientBackground()),
        _withWindowControls(content),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final selectedIndex = _selectedIndex(location);
    final explorerState = ref.watch(explorerControllerProvider);
    final isSelectionMode = explorerState.isSelectionMode;
    final selectedPaths = explorerState.selectedPaths.toList();
    final activeTransferCount =
        ref.watch(transferControllerProvider).pendingCount;

    if (width >= 840) {
      return Scaffold(
        body: _glassBody(
          Row(
            children: [
              NavigationRail(
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) => _go(context, ref, index),
                extended: width >= 1120,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Icon(
                    Icons.folder_copy_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                destinations: [
                  NavigationRailDestination(
                    icon: _NavPill(
                      selected: selectedIndex == 0,
                      child: const Icon(Icons.dashboard_outlined),
                    ),
                    selectedIcon: _NavPill(
                      selected: true,
                      child: const Icon(Icons.dashboard_rounded),
                    ),
                    label: Text('Home'),
                  ),
                  NavigationRailDestination(
                    icon: _NavPill(
                      selected: selectedIndex == 1,
                      child: const Icon(Icons.folder_outlined),
                    ),
                    selectedIcon: _NavPill(
                      selected: true,
                      child: const Icon(Icons.folder_rounded),
                    ),
                    label: Text('Files'),
                  ),
                  NavigationRailDestination(
                    icon: _NavPill(
                      selected: selectedIndex == 2,
                      child: _TransferTabIcon(
                        count: activeTransferCount,
                        icon: const Icon(Icons.sync_alt_outlined),
                      ),
                    ),
                    selectedIcon: _NavPill(
                      selected: true,
                      child: _TransferTabIcon(
                        count: activeTransferCount,
                        icon: const Icon(Icons.sync_alt_rounded),
                      ),
                    ),
                    label: const Text('Transfers'),
                  ),
                  NavigationRailDestination(
                    icon: _NavPill(
                      selected: selectedIndex == 3,
                      child: const Icon(Icons.tune_outlined),
                    ),
                    selectedIcon: _NavPill(
                      selected: true,
                      child: const Icon(Icons.tune_rounded),
                    ),
                    label: Text('Settings'),
                  ),
                  NavigationRailDestination(
                    icon: _NavPill(
                      selected: selectedIndex == 4,
                      child: const Icon(Icons.window_rounded),
                    ),
                    selectedIcon: _NavPill(
                      selected: true,
                      child: const Icon(Icons.window_rounded),
                    ),
                    label: Text('Windows'),
                  ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: child),
            ],
          ),
        ),
        bottomNavigationBar: const _NowPlayingBar(),
      );
    }

    return Scaffold(
      body: _glassBody(child),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _NowPlayingBar(),
          isSelectionMode
              ? SelectionBottomBar(
                  selectedPaths: selectedPaths,
                  onExitSelection: () {
                    ref
                        .read(explorerControllerProvider.notifier)
                        .exitSelectionMode();
                  },
                )
              : NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) => _go(context, ref, index),
                  destinations: [
                    NavigationDestination(
                      icon: _NavPill(
                        selected: selectedIndex == 0,
                        child: const Icon(Icons.dashboard_outlined),
                      ),
                      selectedIcon: _NavPill(
                        selected: true,
                        child: const Icon(Icons.dashboard_rounded),
                      ),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: _NavPill(
                        selected: selectedIndex == 1,
                        child: const Icon(Icons.folder_outlined),
                      ),
                      selectedIcon: _NavPill(
                        selected: true,
                        child: const Icon(Icons.folder_rounded),
                      ),
                      label: 'Files',
                    ),
                    NavigationDestination(
                      icon: _NavPill(
                        selected: selectedIndex == 2,
                        child: _TransferTabIcon(
                          count: activeTransferCount,
                          icon: const Icon(Icons.sync_alt_outlined),
                        ),
                      ),
                      selectedIcon: _NavPill(
                        selected: true,
                        child: _TransferTabIcon(
                          count: activeTransferCount,
                          icon: const Icon(Icons.sync_alt_rounded),
                        ),
                      ),
                      label: 'Transfers',
                    ),
                    NavigationDestination(
                      icon: _NavPill(
                        selected: selectedIndex == 3,
                        child: const Icon(Icons.tune_outlined),
                      ),
                      selectedIcon: _NavPill(
                        selected: true,
                        child: const Icon(Icons.tune_rounded),
                      ),
                      label: 'Settings',
                    ),
                    NavigationDestination(
                      icon: _NavPill(
                        selected: selectedIndex == 4,
                        child: const Icon(Icons.window_rounded),
                      ),
                      selectedIcon: _NavPill(
                        selected: true,
                        child: const Icon(Icons.window_rounded),
                      ),
                      label: 'Windows',
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  int _selectedIndex(String location) {
    if (location.startsWith(AppRoutes.explorer)) {
      return 1;
    }
    if (location.startsWith(AppRoutes.search)) {
      return 1;
    }
    if (location.startsWith(AppRoutes.mediaViewer)) {
      return 1;
    }
    if (location.startsWith(AppRoutes.textViewer)) {
      return 1;
    }
    if (location.startsWith(AppRoutes.pdfViewer)) {
      return 1;
    }
    if (location.startsWith(AppRoutes.epubViewer)) {
      return 1;
    }
    if (location.startsWith(AppRoutes.archiveViewer)) {
      return 1;
    }
    if (location.startsWith(AppRoutes.archiveFilePreview)) {
      return 1;
    }
    if (location.startsWith('/media')) {
      return 1;
    }
    if (location.startsWith(AppRoutes.transfers)) {
      return 2;
    }
    if (location.startsWith(AppRoutes.settings)) {
      return 3;
    }
    return 0;
  }

  void _go(BuildContext context, WidgetRef ref, int index) {
    if (index == 4) {
      _openWindows(context, ref);
      return;
    }

    if (index == 1) {
      ref.read(explorerViewModeProvider.notifier).state = ExplorerViewMode.grid;
    }

    final route = switch (index) {
      1 => AppRoutes.explorer,
      2 => AppRoutes.transfers,
      3 => AppRoutes.settings,
      _ => AppRoutes.home,
    };
    context.go(route);
  }

  void _openWindows(BuildContext context, WidgetRef ref) {
    ref.read(windowManagerProvider.notifier).openSwitcher();
  }

  Widget _withWindowControls(Widget child) => child;
}

class _NowPlayingBar extends StatelessWidget {
  const _NowPlayingBar();

  static const _audioExtensions = {
    '.aac',
    '.flac',
    '.m4a',
    '.mka',
    '.mp3',
    '.ogg',
    '.opus',
    '.wav',
    '.wma',
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: activeLocalMediaNotifier,
      builder: (context, _) {
        final controller = activeLocalMediaController();
        final path = activeLocalMediaPath();
        if (controller == null || path == null) {
          return const SizedBox.shrink();
        }

        return ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final name = p.basename(path);
            final scheme = Theme.of(context).colorScheme;
            final duration = value.duration;
            final position = value.position;

            return Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.92),
                border: Border(
                  top: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.35)),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Rewind 10 seconds',
                    onPressed: () => controller.seekTo(
                      position - const Duration(seconds: 10) < Duration.zero
                          ? Duration.zero
                          : position - const Duration(seconds: 10),
                    ),
                    icon: const Icon(Icons.replay_10_rounded),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        final extension = p.extension(path).toLowerCase();
                        final type = _audioExtensions.contains(extension)
                            ? FileSystemEntryType.audio
                            : FileSystemEntryType.video;
                        context.push(
                          AppRoutes.mediaViewer,
                          extra: FileSystemEntry(
                            name: name,
                            path: path,
                            type: type,
                            modifiedAt: DateTime.now(),
                          ),
                        );
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            duration == Duration.zero
                                ? 'Now playing'
                                : '${_formatDuration(position)} / ${_formatDuration(duration)}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color:
                                      scheme.onSurface.withValues(alpha: 0.68),
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: value.isPlaying ? 'Pause' : 'Play',
                    onPressed: value.isInitialized
                        ? () => value.isPlaying
                            ? controller.pause()
                            : controller.play()
                        : null,
                    icon: Icon(
                      value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    color: scheme.primary,
                  ),
                  IconButton(
                    tooltip: 'Forward 10 seconds',
                    onPressed: duration == Duration.zero
                        ? null
                        : () => controller.seekTo(
                              position + const Duration(seconds: 10) > duration
                                  ? duration
                                  : position + const Duration(seconds: 10),
                            ),
                    icon: const Icon(Icons.forward_10_rounded),
                  ),
                  IconButton(
                    tooltip: 'Close now playing',
                    onPressed: closeActiveLocalMedia,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }
}

class _TransferTabIcon extends StatelessWidget {
  const _TransferTabIcon({
    required this.count,
    required this.icon,
  });

  final int count;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Badge.count(
      count: count,
      isLabelVisible: count > 0,
      backgroundColor: scheme.primary,
      textColor: scheme.onPrimary,
      child: icon,
    );
  }
}

/// Selected-destination pill: monochrome primary gradient + glow, matching
/// the [GlowButton] language. Unselected destinations render the bare icon
/// (the material indicator is transparent by theme).
class _NavPill extends StatelessWidget {
  const _NavPill({required this.child, required this.selected});

  final Widget child;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    if (!selected) return child;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [scheme.primary, glassDeep(scheme.primary)],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.5),
            blurRadius: 14,
          ),
        ],
      ),
      child: child,
    );
  }
}
