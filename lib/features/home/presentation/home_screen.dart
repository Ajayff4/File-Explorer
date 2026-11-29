import 'dart:async';

import 'package:file_explorer/app/router/app_router.dart';
import 'package:file_explorer/features/downloader/presentation/controllers/downloader_controller.dart';
import 'package:file_explorer/features/wallpaper/data/wallpaper_service.dart';
import 'package:file_explorer/features/explorer/domain/entities/file_system_entry.dart';
import 'package:file_explorer/features/explorer/presentation/widgets/file_entry_visuals.dart';
import 'package:file_explorer/features/explorer/presentation/controllers/explorer_controller.dart';
import 'package:file_explorer/features/explorer/presentation/explorer_screen.dart';
import 'package:file_explorer/features/favorites/domain/entities/favorite_location.dart';
import 'package:file_explorer/features/favorites/presentation/controllers/favorites_controller.dart';
import 'package:file_explorer/features/recents/domain/entities/recent_location.dart';
import 'package:file_explorer/features/recents/presentation/controllers/recents_controller.dart';
import 'package:file_explorer/features/media/presentation/media_library_screen.dart';
import 'package:file_explorer/features/settings/presentation/controllers/settings_controller.dart';
import 'package:file_explorer/features/transfers/presentation/controllers/transfer_controller.dart';
import 'package:file_explorer/shared/formatters/byte_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_explorer/app/theme/glass.dart';
import 'package:path/path.dart' as p;

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final explorerState = ref.watch(explorerControllerProvider);
    final favoritesState = ref.watch(favoritesControllerProvider);
    final recentsState = ref.watch(recentsControllerProvider);
    final settings = ref.watch(settingsControllerProvider).settings;
    final transferState = ref.watch(transferControllerProvider);
    final downloaderState = ref.watch(downloaderControllerProvider);
    final summary = explorerState.summary.value;
    final visibleRecents = settings.showFoldersOnlyInHistory
        ? recentsState.locations.where((recent) => recent.isFolder).toList()
        : recentsState.locations;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          actions: [
            IconButton(
              tooltip: 'Search',
              onPressed: () {
                // Reset to storage root so search from Home covers all storage,
                // not the last folder browsed in Explorer.
                final rootPath = _selectedVolumeFor(explorerState)?.path ?? '/';
                ref
                    .read(explorerControllerProvider.notifier)
                    .openDirectory(rootPath);
                context.go(AppRoutes.search);
              },
              icon: const Icon(Icons.search_rounded),
            ),
            IconButton(
              tooltip: 'More',
              icon: const Icon(Icons.more_vert_rounded),
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  showDragHandle: true,
                  builder: (sheetContext) {
                    return SafeArea(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          ListTile(
                            leading: GlassIconChip(
                                icon: Icons.sync_alt_rounded,
                                color: Theme.of(context).colorScheme.primary,
                                size: 40),
                            title: const Text('Transfer Station'),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              context.go(AppRoutes.transfers);
                            },
                          ),
                          ListTile(
                            leading: GlassIconChip(
                                icon: Icons.download_rounded,
                                color: Theme.of(context).colorScheme.primary,
                                size: 40),
                            title: const Text('Downloader'),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              context.go('/downloader');
                            },
                          ),
                          ListTile(
                            leading: GlassIconChip(
                                icon: Icons.hexagon_rounded,
                                color: Theme.of(context).colorScheme.primary,
                                size: 40),
                            title: const Text('Core Features'),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              context.go(AppRoutes.coreFeatures);
                            },
                          ),
                          ListTile(
                            leading: GlassIconChip(
                                icon: Icons.settings_rounded,
                                color: Theme.of(context).colorScheme.primary,
                                size: 40),
                            title: const Text('Settings'),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              context.go(AppRoutes.settings);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          sliver: SliverList.list(
            children: [
              _StoragePanel(summary: summary),
              const SizedBox(height: 8),
              _ShortcutGrid(),
              const SizedBox(height: 20),
              const _ToolsSection(),
              const SizedBox(height: 16),
              const _CoreFeaturesTile(),
              const SizedBox(height: 16),
              _DownloaderTile(state: downloaderState),
              if (settings.showTransferStation) ...[
                const SizedBox(height: 16),
                _TransferStationTile(state: transferState),
              ],
              const SizedBox(height: 20),
              _SectionHeader(
                title: 'Favorites',
                actionLabel: 'Browse',
                onPressed: () => context.go(AppRoutes.explorer),
              ),
              const SizedBox(height: 8),
              if (favoritesState.isLoading)
                const LinearProgressIndicator()
              else if (favoritesState.locations.isEmpty)
                const _EmptyFavoritesTile()
              else
                ...favoritesState.locations.take(5).map(
                      (favorite) => _FavoriteLocationTile(
                        favorite: favorite,
                      ),
                    ),
              const SizedBox(height: 20),
              _SectionHeader(
                title: settings.showFoldersOnlyInHistory
                    ? 'Recent folders'
                    : 'Recent',
                actionLabel: visibleRecents.isEmpty ? 'Browse' : 'Clear',
                onPressed: visibleRecents.isEmpty
                    ? () => context.go(AppRoutes.explorer)
                    : () {
                        ref
                            .read(recentsControllerProvider.notifier)
                            .clearRecents();
                      },
              ),
              const SizedBox(height: 8),
              if (recentsState.isLoading)
                const LinearProgressIndicator()
              else if (visibleRecents.isEmpty)
                const _EmptyRecentsTile()
              else
                ...visibleRecents.take(5).map(
                      (recent) => _RecentLocationTile(
                        recent: recent,
                      ),
                    ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CoreFeaturesTile extends StatelessWidget {
  const _CoreFeaturesTile();

  @override
  Widget build(BuildContext context) {
    return GlassTile(
      child: ListTile(
        leading: GlassIconChip(
            icon: Icons.auto_awesome_rounded,
            color: Theme.of(context).colorScheme.primary,
            size: 44),
        title: const Text('What this app can do'),
        subtitle: const Text('Core features built into File Explorer'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => context.push(AppRoutes.coreFeatures),
      ),
    );
  }
}

class _DownloaderTile extends StatelessWidget {
  const _DownloaderTile({required this.state});

  final DownloaderState state;

  @override
  Widget build(BuildContext context) {
    final summary = _downloaderSummary(context, state);
    return GlassTile(
      child: ListTile(
        leading: GlassIconChip(
            icon: Icons.download_rounded,
            color: Theme.of(context).colorScheme.primary,
            size: 44),
        title: const Text('Downloader'),
        subtitle: Text(summary),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => context.go('/downloader'),
      ),
    );
  }

  String _downloaderSummary(BuildContext context, DownloaderState state) {
    if (state.isLoading) {
      return 'Loading downloads';
    }
    final parts = <String>[];
    if (state.pendingCount > 0) {
      parts.add('${state.pendingCount} active');
    }
    if (state.completedCount > 0) {
      parts.add('${state.completedCount} done');
    }
    if (state.failedCount > 0) {
      parts.add('${state.failedCount} failed');
    }
    return parts.isEmpty
        ? 'Paste a link to download videos and audio'
        : parts.join(' · ');
  }
}

class _TransferStationTile extends StatelessWidget {
  const _TransferStationTile({required this.state});

  final TransferState state;

  @override
  Widget build(BuildContext context) {
    return GlassTile(
      child: ListTile(
        leading: GlassIconChip(
            icon: Icons.sync_alt_rounded,
            color: Theme.of(context).colorScheme.primary,
            size: 44),
        title: const Text('Transfer Station'),
        subtitle: Text(
          '${state.pendingCount} pending - ${state.finishedCount} finished - ${state.failedCount} failed',
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => context.go(AppRoutes.transfers),
      ),
    );
  }
}

class _StoragePanel extends ConsumerWidget {
  const _StoragePanel({required this.summary});

  final StorageSummary? summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final storageSummary = summary;
    final explorerState = ref.watch(explorerControllerProvider);
    final selectedVolume = _selectedVolumeFor(explorerState);

    return GlassCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          // Reset to storage root when clicking from home
          final rootPath = selectedVolume?.path ?? '/';
          // Clear any active type filter so the storage root shows all entries
          ref.read(explorerFilterTypeProvider.notifier).state = null;
          ref.read(explorerControllerProvider.notifier).openDirectory(rootPath);
          context.go(AppRoutes.explorer);
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GlassIconChip(
                      icon: Icons.phone_android_rounded,
                      color: colors.primary,
                      size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      storageSummary?.label ?? 'Storage',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    storageSummary == null
                        ? 'Loading'
                        : '${formatBytes(storageSummary.freeBytes)} free',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              const SizedBox(height: 16),
              GlassMeterBar(
                fraction: storageSummary?.usedFraction ?? 0,
                color: colors.primary,
                height: 12,
              ),
              const SizedBox(height: 10),
              Text(
                storageSummary == null
                    ? 'Checking available storage'
                    : '${formatBytes(storageSummary.usedBytes)} used of ${formatBytes(storageSummary.totalBytes)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

StorageVolume? _selectedVolumeFor(ExplorerState state) {
  final listingVolume = state.listing.value?.volume;
  if (listingVolume != null) {
    return listingVolume;
  }

  final volumes = state.volumes.value ?? const <StorageVolume>[];
  for (final volume in volumes) {
    if (state.currentPath.startsWith(volume.path)) {
      return volume;
    }
  }
  return volumes.isEmpty ? null : volumes.first;
}

Color _colorForShortcut(BuildContext context, MediaLibraryKind kind) {
  return switch (kind.type) {
    FileSystemEntryType.image => FileEntryColors.image,
    FileSystemEntryType.video => FileEntryColors.video,
    FileSystemEntryType.audio => FileEntryColors.audio,
    FileSystemEntryType.document => FileEntryColors.document,
    FileSystemEntryType.archive => FileEntryColors.archive,
    FileSystemEntryType.app => FileEntryColors.app,
    _ => Theme.of(context).colorScheme.primary,
  };
}

class _ShortcutGrid extends StatelessWidget {
  const _ShortcutGrid();

  @override
  Widget build(BuildContext context) {
    const shortcuts = [
      _Shortcut('Images', Icons.image_outlined, MediaLibraryKind.images),
      _Shortcut('Video', Icons.movie_outlined, MediaLibraryKind.videos),
      _Shortcut('Audio', Icons.music_note_outlined, MediaLibraryKind.audio),
      _Shortcut('Apps', Icons.apps_outlined, MediaLibraryKind.apps),
      _Shortcut(
          'Archives', Icons.inventory_2_outlined, MediaLibraryKind.archives),
      _Shortcut(
          'Documents', Icons.description_outlined, MediaLibraryKind.documents),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 920 ? 6 : 3;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: shortcuts.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: columns == 6 ? 1.15 : 0.92,
          ),
          itemBuilder: (context, index) {
            final shortcut = shortcuts[index];
            return GlassTile(
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  context.go(AppRoutes.media(shortcut.libraryKind));
                },
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        shortcut.icon,
                        size: 34,
                        color: _colorForShortcut(context, shortcut.libraryKind),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        shortcut.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Saves the device's current home and lock wallpapers into
/// `File Explorer/Wallpaper` and reports the result via a SnackBar.
Future<void> _saveCurrentWallpaper(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final saved = await saveCurrentWallpapers();
    final kinds = <String>[];
    if (saved.homePath != null) kinds.add('Home');
    if (saved.lockPath != null) kinds.add('Lock');
    if (kinds.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not read wallpaper. Grant all-files access and retry.',
          ),
        ),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Saved ${kinds.join(' + ')} wallpaper to File Explorer/Wallpaper',
        ),
        action: SnackBarAction(
          label: 'Open',
          onPressed: () {
            ref
                .read(explorerControllerProvider.notifier)
                .openDirectory(saved.directory);
            context.go(AppRoutes.explorer);
          },
        ),
      ),
    );
  } on PlatformException catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text('Save wallpaper failed: ${error.message}')),
    );
  }
}

class _ToolsSection extends ConsumerWidget {
  const _ToolsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rootPath =
        _selectedVolumeFor(ref.watch(explorerControllerProvider))?.path ?? '/';

    final tools = <_Tool>[
      _Tool(
        icon: Icons.music_note_rounded,
        label: 'Audio Player',
        color: const Color(0xFF7C3AED),
        onTap: () => context.push(AppRoutes.media(MediaLibraryKind.audio)),
      ),
      _Tool(
        icon: Icons.movie_rounded,
        label: 'Video Player',
        color: const Color(0xFF2563EB),
        onTap: () => context.push(AppRoutes.media(MediaLibraryKind.videos)),
      ),
      _Tool(
        icon: Icons.apps_rounded,
        label: 'App Manager',
        color: const Color(0xFF5E35B1),
        onTap: () => context.push(AppRoutes.appManager),
      ),
      _Tool(
        icon: Icons.merge_type_rounded,
        label: 'Video Merger',
        color: const Color(0xFF6D4C41),
        onTap: () => context.push(AppRoutes.videoMerge),
      ),
      _Tool(
        icon: Icons.folder_zip_rounded,
        label: 'Archiver',
        color: const Color(0xFF8D6E63),
        onTap: () => context.push(AppRoutes.media(MediaLibraryKind.archives)),
      ),
      _Tool(
        icon: Icons.download_rounded,
        label: 'Downloader',
        color: const Color(0xFFD81B60),
        onTap: () => context.push('/downloader'),
      ),
      _Tool(
        icon: Icons.fiber_new_rounded,
        label: 'New Files',
        color: const Color(0xFF00897B),
        onTap: () => context.push(AppRoutes.newFiles),
      ),
      _Tool(
        icon: Icons.pie_chart_rounded,
        label: 'Analyzer',
        color: const Color(0xFF059669),
        onTap: () => context.push(AppRoutes.analyzer, extra: rootPath),
      ),
      _Tool(
        icon: Icons.delete_rounded,
        label: 'Recycle',
        color: const Color(0xFFDC2626),
        onTap: () => context.push(AppRoutes.recycleBin, extra: rootPath),
      ),
      _Tool(
        icon: Icons.lock_rounded,
        label: 'Encryptor',
        color: const Color(0xFF546E7A),
        onTap: () => context.push(AppRoutes.encryptor),
      ),
      _Tool(
        icon: Icons.qr_code_scanner_rounded,
        label: 'QR scanner',
        color: const Color(0xFF00897B),
        onTap: () => context.push(AppRoutes.qrScanner),
      ),
      _Tool(
        icon: Icons.wifi_rounded,
        label: 'Share',
        color: const Color(0xFF1E88E5),
        onTap: () => context.push(AppRoutes.nearbyShare),
      ),
      _Tool(
        icon: Icons.dns_rounded,
        label: 'FTP',
        color: const Color(0xFF1565C0),
        onTap: () => context.push(AppRoutes.ftp),
      ),
      _Tool(
        icon: Icons.wallpaper_rounded,
        label: 'Save Wallpaper',
        color: const Color(0xFF7E57C2),
        onTap: () => _saveCurrentWallpaper(context, ref),
      ),
    ];

    return GlassCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tileWidth = ((constraints.maxWidth - 40) / 4).floorToDouble();
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 12,
              children: [
                for (final tool in tools)
                  SizedBox(width: tileWidth, child: _ToolTile(tool: tool)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({required this.tool});

  final _Tool tool;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: tool.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tool.icon, size: 30, color: tool.color),
            const SizedBox(height: 6),
            Text(
              tool.label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _Tool {
  const _Tool({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onPressed,
  });
  final String title;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        TextButton(onPressed: onPressed, child: Text(actionLabel)),
      ],
    );
  }
}

class _RecentLocationTile extends ConsumerWidget {
  const _RecentLocationTile({required this.recent});

  final RecentLocation recent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GlassTile(
      child: ListTile(
        leading: GlassIconChip(
          icon: recent.isFolder
              ? Icons.folder_open_rounded
              : Icons.insert_drive_file,
          color: Theme.of(context).colorScheme.primary,
          size: 48,
        ),
        title: Text(
          recent.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          recent.path,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: () {
          final pathToOpen =
              recent.isFolder ? recent.path : p.dirname(recent.path);
          ref.read(explorerControllerProvider.notifier).openDirectory(
                pathToOpen,
                recordRecent: false,
              );
          context.go(AppRoutes.explorer);
        },
        trailing: IconButton(
          tooltip: 'Remove recent',
          onPressed: () {
            ref.read(recentsControllerProvider.notifier).removeRecent(
                  recent.path,
                );
          },
          icon: const Icon(Icons.close_rounded),
        ),
      ),
    );
  }
}

class _EmptyRecentsTile extends StatelessWidget {
  const _EmptyRecentsTile();

  @override
  Widget build(BuildContext context) {
    return GlassTile(
      child: ListTile(
        leading: GlassIconChip(
          icon: Icons.history_rounded,
          color: Theme.of(context).colorScheme.primary,
          size: 44,
        ),
        title: const Text('No recent folders yet'),
      ),
    );
  }
}

class _FavoriteLocationTile extends ConsumerWidget {
  const _FavoriteLocationTile({required this.favorite});

  final FavoriteLocation favorite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GlassTile(
      child: ListTile(
        leading: const GlassIconChip(
            icon: Icons.star_rounded, color: Colors.amber, size: 44),
        title: Text(
          favorite.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          favorite.path,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: () {
          ref.read(explorerControllerProvider.notifier).openDirectory(
                favorite.path,
              );
          context.go(AppRoutes.explorer);
        },
        trailing: IconButton(
          tooltip: 'Remove favorite',
          onPressed: () {
            ref
                .read(favoritesControllerProvider.notifier)
                .removeFavorite(favorite.path);
          },
          icon: const Icon(Icons.close_rounded),
        ),
      ),
    );
  }
}

class _EmptyFavoritesTile extends StatelessWidget {
  const _EmptyFavoritesTile();

  @override
  Widget build(BuildContext context) {
    return GlassTile(
      child: ListTile(
        leading: GlassIconChip(
          icon: Icons.star_border_rounded,
          color: Colors.amber,
          size: 44,
        ),
        title: const Text('No favorite folders yet'),
      ),
    );
  }
}

class _Shortcut {
  const _Shortcut(this.label, this.icon, this.libraryKind);

  final String label;
  final IconData icon;
  final MediaLibraryKind libraryKind;
}
