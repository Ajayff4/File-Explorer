import 'dart:io';

import 'package:file_explorer/app/theme/glass.dart';
import 'package:file_explorer/features/explorer/domain/entities/file_system_entry.dart';
import 'package:file_explorer/features/media/domain/video_merge.dart';
import 'package:file_explorer/features/media/presentation/widgets/media_thumbnail.dart';
import 'package:file_explorer/features/transfers/domain/entities/transfer_task.dart';
import 'package:file_explorer/features/transfers/presentation/controllers/transfer_controller.dart';
import 'package:file_explorer/shared/formatters/byte_format.dart';
import 'package:file_explorer/shared/widgets/folder_picker_sheet.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

class VideoMergeScreen extends ConsumerStatefulWidget {
  const VideoMergeScreen({required this.initialPaths, super.key});

  final List<String> initialPaths;

  @override
  ConsumerState<VideoMergeScreen> createState() => _VideoMergeScreenState();
}

class _VideoMergeScreenState extends ConsumerState<VideoMergeScreen> {
  late final List<String> _clips = List.of(widget.initialPaths);
  late final TextEditingController _nameController;
  late String _outputFolder;
  String _outputFormat = 'mp4';
  String? _nameError;
  bool _queueing = false;

  bool get _hasInvalidSelection {
    return _clips.length < 2 || _clips.any((path) => !isVideoPath(path));
  }

  @override
  void initState() {
    super.initState();
    _outputFolder = _clips.isEmpty ? '/' : p.dirname(_clips.first);
    _nameController = TextEditingController(
      text: defaultMergedVideoName(DateTime.now()),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      final clip = _clips.removeAt(oldIndex);
      _clips.insert(newIndex, clip);
    });
  }

  void _removeClip(int index) {
    setState(() => _clips.removeAt(index));
  }

  Future<void> _pickClips() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: const [
        'mp4',
        'mkv',
        'mov',
        'webm',
        'avi',
        'm4v',
        '3gp'
      ],
    );
    if (result == null) return;

    final paths = result.paths.whereType<String>().where(isVideoPath).toList();
    if (paths.isEmpty || !mounted) return;

    setState(() {
      _clips
        ..clear()
        ..addAll(paths);
      _outputFolder = p.dirname(paths.first);
      _nameError = null;
    });
  }

  Future<void> _pickOutputFolder() async {
    final folder = await pickFolder(
      context,
      ref,
      currentPath: _outputFolder,
    );
    if (folder != null && mounted) {
      setState(() => _outputFolder = folder);
    }
  }

  Future<void> _queueMerge() async {
    if (_queueing) {
      return;
    }
    final name = normalizeMergedVideoName(
      p.setExtension(_nameController.text.trim(), '.$_outputFormat'),
    );
    if (!isValidMergedVideoName(name)) {
      setState(() => _nameError = 'Enter a valid file name');
      return;
    }
    setState(() {
      _queueing = true;
      _nameError = null;
    });
    try {
      final outputPath = await _uniqueOutputPath(
        p.join(_outputFolder, name),
      );
      if (!mounted) {
        return;
      }
      final totalBytes = _totalBytes();
      ref.read(transferControllerProvider.notifier).queueOperation(
            operation: TransferOperation.mergeVideos,
            sourcePaths: List.unmodifiable(_clips),
            displayName: p.basename(outputPath),
            destinationPath: outputPath,
            totalBytes: totalBytes == 0 ? null : totalBytes,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on FileSystemException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _queueing = false);
      }
    }
  }

  Future<String> _uniqueOutputPath(String candidate) async {
    if (!await File(candidate).exists()) {
      return candidate;
    }
    final extension = p.extension(candidate);
    final base = p.basenameWithoutExtension(candidate);
    final folder = p.dirname(candidate);
    for (var index = 1; index < 1000; index++) {
      final path = p.join(folder, '$base ($index)$extension');
      if (!await File(path).exists()) {
        return path;
      }
    }
    throw const FileSystemException(
      'Could not find an available output file name',
    );
  }

  int _totalBytes() {
    var total = 0;
    for (final path in _clips) {
      try {
        total += File(path).lengthSync();
      } on FileSystemException {
        // The native merge reports unreadable clips with a clear error.
      }
    }
    return total;
  }

  FileSystemEntry _entryFor(String path) {
    return FileSystemEntry(
      name: p.basename(path),
      path: path,
      type: FileSystemEntryType.video,
      modifiedAt: DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canQueue = !_hasInvalidSelection && !_queueing && _clips.length >= 2;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const Text('Merge videos'),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: GlassAmbientBackground()),
          SafeArea(
            top: false,
            bottom: true,
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.fromLTRB(16, kToolbarHeight + 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MergeSummary(
                    clipCount: _clips.length,
                    totalBytes: _totalBytes(),
                  ),
                  if (_hasInvalidSelection)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        'Select at least two video files to merge.',
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (_clips.isEmpty)
                    SizedBox(
                      height: 120,
                      child: Center(
                        child: OutlinedButton.icon(
                          onPressed: _pickClips,
                          icon: const Icon(Icons.add_photo_alternate_rounded),
                          label: const Text('Select videos'),
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: (_clips.length * 72.0).clamp(144.0, 280.0),
                      child: ReorderableListView.builder(
                        buildDefaultDragHandles: false,
                        padding: const EdgeInsets.only(bottom: 8),
                        itemCount: _clips.length,
                        onReorderItem: _reorder,
                        itemBuilder: (context, index) {
                          final path = _clips[index];
                          return Padding(
                            key: ValueKey(path),
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: _ClipTile(
                              entry: _entryFor(path),
                              index: index,
                              onRemove: () => _removeClip(index),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 8),
                  _OutputCard(
                    outputFolder: _outputFolder,
                    nameController: _nameController,
                    outputFormat: _outputFormat,
                    onFormatChanged: (format) {
                      setState(() {
                        _outputFormat = format;
                        final baseName = p.basenameWithoutExtension(
                          _nameController.text,
                        );
                        _nameController.text = '$baseName.$format';
                        _nameError = null;
                      });
                    },
                    nameError: _nameError,
                    onPickFolder: _pickOutputFolder,
                    onNameChanged: (_) {
                      if (_nameError != null) {
                        setState(() => _nameError = null);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: canQueue ? _queueMerge : null,
                    icon: _queueing
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.merge_type_rounded),
                    label: const Text('Queue merge'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MergeSummary extends StatelessWidget {
  const _MergeSummary({
    required this.clipCount,
    required this.totalBytes,
  });

  final int clipCount;
  final int totalBytes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          GlassIconChip(
            icon: Icons.movie_filter_rounded,
            color: scheme.primary,
            size: 46,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$clipCount clip${clipCount == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  totalBytes > 0
                      ? '${formatBytes(totalBytes)} total · drag to reorder'
                      : 'Drag to reorder',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClipTile extends StatelessWidget {
  const _ClipTile({
    required this.entry,
    required this.index,
    required this.onRemove,
  });

  final FileSystemEntry entry;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    var sizeBytes = 0;
    try {
      sizeBytes = File(entry.path).lengthSync();
    } on FileSystemException {
      // Shown as unknown size.
    }
    return GlassTile(
      borderRadius: 16,
      padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                Icons.drag_indicator_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          MediaThumbnail(
            entry: entry,
            dimension: 48,
            fallback: Icon(
              Icons.movie_rounded,
              color: scheme.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  sizeBytes > 0 ? formatBytes(sizeBytes) : 'Size unknown',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}

class _OutputCard extends StatelessWidget {
  const _OutputCard({
    required this.outputFolder,
    required this.nameController,
    required this.outputFormat,
    required this.onFormatChanged,
    required this.nameError,
    required this.onPickFolder,
    required this.onNameChanged,
  });

  final String outputFolder;
  final TextEditingController nameController;
  final String outputFormat;
  final ValueChanged<String> onFormatChanged;
  final String? nameError;
  final VoidCallback onPickFolder;
  final ValueChanged<String> onNameChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Save to',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: onPickFolder,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.folder_rounded, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      outputFolder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: scheme.outline),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Output file name',
                    helperText: '$outputFormat · existing files are kept',
                    errorText: nameError,
                  ),
                  onChanged: onNameChanged,
                  textInputAction: TextInputAction.done,
                ),
              ),
              const SizedBox(width: 12),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: outputFormat,
                  onChanged: (value) {
                    if (value != null) onFormatChanged(value);
                  },
                  items: const [
                    DropdownMenuItem(value: 'mp4', child: Text('MP4')),
                    DropdownMenuItem(value: 'mkv', child: Text('MKV')),
                    DropdownMenuItem(value: 'mov', child: Text('MOV')),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'MKV and MOV use FFmpeg re-encoding',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
