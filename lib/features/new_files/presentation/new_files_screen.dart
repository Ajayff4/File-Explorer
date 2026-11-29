import 'dart:async';

import 'package:file_explorer/app/router/app_router.dart';
import 'package:file_explorer/app/theme/glass.dart';
import 'package:file_explorer/features/explorer/presentation/controllers/explorer_controller.dart';
import 'package:file_explorer/features/explorer/presentation/widgets/file_entry_visuals.dart';
import 'package:file_explorer/features/media/presentation/widgets/media_thumbnail.dart';
import 'package:file_explorer/features/new_files/data/new_files_repository.dart';
import 'package:file_explorer/features/new_files/domain/entities/new_file_activity.dart';
import 'package:file_explorer/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class NewFilesScreen extends ConsumerStatefulWidget {
  const NewFilesScreen({super.key});

  @override
  ConsumerState<NewFilesScreen> createState() => _NewFilesScreenState();
}

class _NewFilesScreenState extends ConsumerState<NewFilesScreen> {
  List<NewFileActivity> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ref.read(newFilesRepositoryProvider).loadNewFiles();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = groupNewFiles(_items);
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Files'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _buildBody(groups),
    );
  }

  Widget _buildBody(List<NewFileGroup> groups) {
    if (_loading) return const AppLoadingIndicator();
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 40),
              const SizedBox(height: 12),
              const Text('Could not load new files'),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (groups.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inbox_outlined, size: 44),
              SizedBox(height: 12),
              Text('No new files found'),
            ],
          ),
        ),
      );
    }

    final children = <Widget>[];
    NewFilesPeriod? previousPeriod;
    for (final group in groups) {
      if (group.period != previousPeriod) {
        children.add(_PeriodHeading(label: group.period.label));
        previousPeriod = group.period;
      }
      children.add(_NewFileGroupTile(group: group));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: children,
    );
  }
}

class _PeriodHeading extends StatelessWidget {
  const _PeriodHeading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Text(label, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

class _NewFileGroupTile extends ConsumerWidget {
  const _NewFileGroupTile({required this.group});

  final NewFileGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void openFolder() {
      ref.read(explorerControllerProvider.notifier).openDirectory(
            group.folderPath,
            recordRecent: false,
          );
      context.go(AppRoutes.explorer);
    }

    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassTile(
        borderRadius: 12,
        onTap: openFolder,
        child: SizedBox(
          height: 88,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _ThumbnailPreview(
                  item: group.items.first,
                  count: group.items.length,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${group.fileSummary} from ${group.folderName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _relativeTime(group.latestAddedAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        group.folderPath,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _relativeTime(DateTime addedAt) {
    final difference = DateTime.now().difference(addedAt);
    if (difference.isNegative || difference.inMinutes == 0) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes} min ago';
    if (difference.inHours < 24) return '${difference.inHours} hr ago';
    return '${difference.inDays} days ago';
  }
}

class _ThumbnailPreview extends StatelessWidget {
  const _ThumbnailPreview({required this.item, required this.count});

  final NewFileActivity item;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox.square(
      dimension: 68,
      child: Stack(
        children: [
          Positioned.fill(
            child: MediaThumbnail(
              entry: item.entry,
              dimension: 68,
              fallback: fileIconForEntry(context, item.entry, size: 36),
            ),
          ),
          if (count > 1)
            Positioned(
              right: 4,
              bottom: 4,
              child: Container(
                constraints: const BoxConstraints(minWidth: 24),
                height: 24,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: colorScheme.scrim.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colorScheme.onInverseSurface,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
