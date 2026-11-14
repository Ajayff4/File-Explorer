import 'package:file_explorer/app/theme/glass.dart';
import 'package:file_explorer/features/explorer/domain/entities/file_system_entry.dart';
import 'package:file_explorer/features/media/presentation/widgets/media_thumbnail.dart';
import 'package:file_explorer/shared/formatters/byte_format.dart';
import 'package:file_explorer/shared/formatters/number_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

class FileEntryColors {
  const FileEntryColors._();

  static const pdf = Color(0xFFE53935);
  static const word = Color(0xFF2B579A);
  static const excel = Color(0xFF217346);
  static const powerpoint = Color(0xFFD24726);
  static const epub = Color(0xFF5E35B1);
  static const javascript = Color(0xFFF7DF1E);
  static const typescript = Color(0xFF3178C6);
  static const python = Color(0xFF3776AB);
  static const html = Color(0xFFE34F26);
  static const css = Color(0xFF1572B6);
  static const java = Color(0xFFB85C1E);
  static const kotlin = Color(0xFF7F52FF);
  static const cpp = Color(0xFF00599C);
  static const csharp = Color(0xFF239120);
  static const go = Color(0xFF00ADD8);
  static const rust = Color(0xFFB7410E);
  static const swift = Color(0xFFF05138);
  static const php = Color(0xFF777BB4);
  static const ruby = Color(0xFFCC342D);
  static const lua = Color(0xFF2C2D72);
  static const rLang = Color(0xFF276DC3);
  static const shell = Color(0xFF2E7D32);
  static const sql = Color(0xFF336791);
  static const dart = Color(0xFF0175C2);
  static const markdown = Color(0xFF527DA3);
  static const font = Color(0xFF8E24AA);
  static const design = Color(0xFFD81B60);
  static const disk = Color(0xFF78909C);
  static const document = Color(0xFF1E88E5);
  static const spreadsheet = Color(0xFF43A047);
  static const presentation = Color(0xFFE53935);
  static const text = Color(0xFF78909C);
  static const data = Color(0xFFFFB300);
  static const xml = Color(0xFFF1662A);
  static const code = Color(0xFF7E57C2);
  static const archive = Color(0xFF8D6E63);
  static const app = Color(0xFF66BB6A);
  static const image = Color(0xFFEC407A);
  static const video = Color(0xFFAB47BC);
  static const audio = Color(0xFF26A69A);
  static const executable = Color(0xFF607D8B);
  static const encrypted = Color(0xFF546E7A);
  static const haskell = Color(0xFF5E5086);
  static const powershell = Color(0xFF012456);
  static const debian = Color(0xFFA80030);
  static const redhat = Color(0xFFEE0000);
}

class FileTypeArtworkData {
  const FileTypeArtworkData({
    required this.color,
    required this.icon,
  });

  final Color color;
  final IconData icon;
}

FileTypeArtworkData fileTypeArtworkForName(
  String name, {
  FileSystemEntryType type = FileSystemEntryType.other,
}) {
  final extension = _extensionFor(name);
  return switch (extension) {
    'pdf' => FileTypeArtworkData(
        color: FileEntryColors.pdf,
        icon: TablerIcons.file_type_pdf,
      ),
    'doc' => FileTypeArtworkData(
        color: FileEntryColors.word,
        icon: TablerIcons.file_type_doc,
      ),
    'docx' || 'odt' || 'rtf' || 'pages' => FileTypeArtworkData(
        color: FileEntryColors.word,
        icon: TablerIcons.file_type_docx,
      ),
    'xls' || 'xlsx' || 'ods' || 'numbers' => FileTypeArtworkData(
        color: FileEntryColors.excel,
        icon: TablerIcons.file_type_xls,
      ),
    'csv' => FileTypeArtworkData(
        color: FileEntryColors.excel,
        icon: TablerIcons.file_type_csv,
      ),
    'ppt' || 'pptx' || 'odp' || 'key' => FileTypeArtworkData(
        color: FileEntryColors.powerpoint,
        icon: TablerIcons.file_type_ppt,
      ),
    'txt' || 'log' || 'text' => FileTypeArtworkData(
        color: FileEntryColors.text,
        icon: TablerIcons.file_type_txt,
      ),
    'md' || 'markdown' || 'mdx' => FileTypeArtworkData(
        color: FileEntryColors.markdown,
        icon: TablerIcons.markdown,
      ),
    'epub' || 'mobi' || 'azw3' => FileTypeArtworkData(
        color: FileEntryColors.epub,
        icon: TablerIcons.book_2,
      ),
    'json' || 'jsonc' || 'json5' => FileTypeArtworkData(
        color: FileEntryColors.data,
        icon: TablerIcons.json,
      ),
    'xml' || 'xsl' || 'xslt' || 'xaml' => FileTypeArtworkData(
        color: FileEntryColors.xml,
        icon: TablerIcons.file_type_xml,
      ),
    'yaml' ||
    'yml' ||
    'toml' ||
    'ini' ||
    'cfg' ||
    'conf' =>
      FileTypeArtworkData(
        color: FileEntryColors.text,
        icon: TablerIcons.braces,
      ),
    'html' || 'htm' => FileTypeArtworkData(
        color: FileEntryColors.html,
        icon: TablerIcons.file_type_html,
      ),
    'css' || 'scss' || 'sass' || 'less' => FileTypeArtworkData(
        color: FileEntryColors.css,
        icon: TablerIcons.file_type_css,
      ),
    'js' || 'mjs' || 'cjs' => FileTypeArtworkData(
        color: FileEntryColors.javascript,
        icon: TablerIcons.file_type_js,
      ),
    'jsx' => FileTypeArtworkData(
        color: FileEntryColors.javascript,
        icon: TablerIcons.file_type_jsx,
      ),
    'ts' || 'mts' || 'cts' => FileTypeArtworkData(
        color: FileEntryColors.typescript,
        icon: TablerIcons.file_type_ts,
      ),
    'tsx' => FileTypeArtworkData(
        color: FileEntryColors.typescript,
        icon: TablerIcons.file_type_tsx,
      ),
    'vue' => FileTypeArtworkData(
        color: const Color(0xFF41B883),
        icon: TablerIcons.file_type_vue,
      ),
    'dart' => FileTypeArtworkData(
        color: FileEntryColors.dart,
        icon: TablerIcons.brand_flutter,
      ),
    'py' || 'pyw' || 'pyi' => FileTypeArtworkData(
        color: FileEntryColors.python,
        icon: TablerIcons.brand_python,
      ),
    'java' => FileTypeArtworkData(
        color: FileEntryColors.java,
        icon: TablerIcons.coffee,
      ),
    'kt' || 'kts' => FileTypeArtworkData(
        color: FileEntryColors.kotlin,
        icon: TablerIcons.brand_kotlin,
      ),
    'c' || 'h' => FileTypeArtworkData(
        color: FileEntryColors.cpp,
        icon: TablerIcons.letter_c,
      ),
    'cpp' || 'cc' || 'cxx' || 'hpp' || 'hh' => FileTypeArtworkData(
        color: FileEntryColors.cpp,
        icon: TablerIcons.brand_cpp,
      ),
    'cs' => FileTypeArtworkData(
        color: FileEntryColors.csharp,
        icon: TablerIcons.hash,
      ),
    'go' => FileTypeArtworkData(
        color: FileEntryColors.go,
        icon: TablerIcons.brand_golang,
      ),
    'rs' => FileTypeArtworkData(
        color: FileEntryColors.rust,
        icon: TablerIcons.brand_rust,
      ),
    'swift' => FileTypeArtworkData(
        color: FileEntryColors.swift,
        icon: TablerIcons.brand_swift,
      ),
    'php' || 'phtml' => FileTypeArtworkData(
        color: FileEntryColors.php,
        icon: TablerIcons.file_type_php,
      ),
    'rb' || 'rake' => FileTypeArtworkData(
        color: FileEntryColors.ruby,
        icon: TablerIcons.diamond,
      ),
    'lua' => FileTypeArtworkData(
        color: FileEntryColors.lua,
        icon: TablerIcons.moon,
      ),
    'r' || 'rmd' => FileTypeArtworkData(
        color: FileEntryColors.rLang,
        icon: TablerIcons.letter_r,
      ),
    'hs' => FileTypeArtworkData(
        color: FileEntryColors.haskell,
        icon: TablerIcons.lambda,
      ),
    'sh' || 'bash' || 'zsh' || 'fish' => FileTypeArtworkData(
        color: FileEntryColors.shell,
        icon: TablerIcons.terminal,
      ),
    'ps1' || 'psm1' => FileTypeArtworkData(
        color: FileEntryColors.powershell,
        icon: TablerIcons.brand_powershell,
      ),
    'sql' => FileTypeArtworkData(
        color: FileEntryColors.sql,
        icon: TablerIcons.file_type_sql,
      ),
    'db' || 'sqlite' || 'sqlite3' => FileTypeArtworkData(
        color: FileEntryColors.sql,
        icon: TablerIcons.database,
      ),
    'zip' => FileTypeArtworkData(
        color: FileEntryColors.archive,
        icon: TablerIcons.file_type_zip,
      ),
    'tar' ||
    'tgz' ||
    'tbz2' ||
    'txz' ||
    'gz' ||
    'bz2' ||
    'xz' ||
    '7z' ||
    'rar' ||
    'zst' =>
      FileTypeArtworkData(
        color: FileEntryColors.archive,
        icon: TablerIcons.file_zip,
      ),
    'apk' || 'apks' || 'xapk' || 'apkm' || 'aab' => FileTypeArtworkData(
        color: FileEntryColors.app,
        icon: TablerIcons.brand_android,
      ),
    'exe' || 'msi' => FileTypeArtworkData(
        color: FileEntryColors.executable,
        icon: TablerIcons.brand_windows,
      ),
    'deb' => FileTypeArtworkData(
        color: FileEntryColors.debian,
        icon: TablerIcons.brand_debian,
      ),
    'rpm' => FileTypeArtworkData(
        color: FileEntryColors.redhat,
        icon: TablerIcons.brand_redhat,
      ),
    'iso' || 'img' || 'dmg' => FileTypeArtworkData(
        color: FileEntryColors.disk,
        icon: TablerIcons.disc,
      ),
    'torrent' => FileTypeArtworkData(
        color: FileEntryColors.document,
        icon: TablerIcons.download,
      ),
    'ttf' || 'otf' || 'woff' || 'woff2' => FileTypeArtworkData(
        color: FileEntryColors.font,
        icon: TablerIcons.file_typography,
      ),
    'psd' => FileTypeArtworkData(
        color: FileEntryColors.design,
        icon: TablerIcons.brand_adobe_photoshop,
      ),
    'ai' || 'xd' => FileTypeArtworkData(
        color: FileEntryColors.design,
        icon: TablerIcons.brand_adobe,
      ),
    'fig' => FileTypeArtworkData(
        color: FileEntryColors.design,
        icon: TablerIcons.brand_figma,
      ),
    'sketch' => FileTypeArtworkData(
        color: FileEntryColors.design,
        icon: TablerIcons.brand_sketch,
      ),
    'ff4' => FileTypeArtworkData(
        color: FileEntryColors.encrypted,
        icon: TablerIcons.lock,
      ),
    'jpg' || 'jpeg' => FileTypeArtworkData(
        color: FileEntryColors.image,
        icon: TablerIcons.file_type_jpg,
      ),
    'png' => FileTypeArtworkData(
        color: FileEntryColors.image,
        icon: TablerIcons.file_type_png,
      ),
    'bmp' => FileTypeArtworkData(
        color: FileEntryColors.image,
        icon: TablerIcons.file_type_bmp,
      ),
    'svg' => FileTypeArtworkData(
        color: FileEntryColors.image,
        icon: TablerIcons.file_type_svg,
      ),
    'gif' ||
    'webp' ||
    'heic' ||
    'heif' ||
    'avif' ||
    'tif' ||
    'tiff' =>
      FileTypeArtworkData(
        color: FileEntryColors.image,
        icon: TablerIcons.photo,
      ),
    'mp4' ||
    'mkv' ||
    'mov' ||
    'webm' ||
    'avi' ||
    '3gp' ||
    'm4v' =>
      FileTypeArtworkData(
        color: FileEntryColors.video,
        icon: TablerIcons.movie,
      ),
    'mp3' ||
    'flac' ||
    'wav' ||
    'm4a' ||
    'ogg' ||
    'aac' ||
    'opus' ||
    'wma' =>
      FileTypeArtworkData(
        color: FileEntryColors.audio,
        icon: TablerIcons.music,
      ),
    _ => switch (type) {
        FileSystemEntryType.image => FileTypeArtworkData(
            color: FileEntryColors.image,
            icon: TablerIcons.photo,
          ),
        FileSystemEntryType.video => FileTypeArtworkData(
            color: FileEntryColors.video,
            icon: TablerIcons.movie,
          ),
        FileSystemEntryType.audio => FileTypeArtworkData(
            color: FileEntryColors.audio,
            icon: TablerIcons.music,
          ),
        FileSystemEntryType.document => FileTypeArtworkData(
            color: FileEntryColors.document,
            icon: TablerIcons.file_description,
          ),
        FileSystemEntryType.archive => FileTypeArtworkData(
            color: FileEntryColors.archive,
            icon: TablerIcons.file_zip,
          ),
        FileSystemEntryType.app => FileTypeArtworkData(
            color: FileEntryColors.app,
            icon: TablerIcons.brand_android,
          ),
        _ => FileTypeArtworkData(
            color: FileEntryColors.text,
            icon: TablerIcons.file_unknown,
          ),
      },
  };
}

class FileTypeArtwork extends StatelessWidget {
  const FileTypeArtwork({
    required this.name,
    this.type = FileSystemEntryType.other,
    this.size = 40,
    super.key,
  });

  final String name;
  final FileSystemEntryType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final artwork = fileTypeArtworkForName(name, type: type);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = artwork.color;
    final radius = size * 0.24;
    final innerRadius = BorderRadius.circular((radius - 1).clamp(0, size));
    final glyphColor = isDark
        ? Color.lerp(tint, Colors.white, 0.28)!
        : Color.lerp(
            tint,
            Colors.black,
            tint.computeLuminance() > 0.4 ? 0.35 : 0.15,
          )!;
    final glyphSize = size * (size < 26 ? 0.64 : 0.58);

    return SizedBox.square(
      dimension: size,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    Colors.white.withValues(alpha: 0.38),
                    Colors.white.withValues(alpha: 0.12),
                    Colors.white.withValues(alpha: 0.03),
                    Colors.white.withValues(alpha: 0.18),
                  ]
                : [
                    Colors.white,
                    Colors.white.withValues(alpha: 0.6),
                    tint.withValues(alpha: 0.18),
                    Colors.white.withValues(alpha: 0.85),
                  ],
            stops: const [0.0, 0.3, 0.7, 1.0],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.14),
              blurRadius: size * 0.18,
              offset: Offset(0, size * 0.05),
            ),
            BoxShadow(
              color: tint.withValues(alpha: isDark ? 0.2 : 0.18),
              blurRadius: size * 0.28,
              spreadRadius: -size * 0.04,
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(size * 0.018),
          child: ClipRRect(
            borderRadius: innerRadius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0D0F18).withValues(alpha: 0.3)
                        : Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        tint.withValues(alpha: isDark ? 0.34 : 0.28),
                        tint.withValues(alpha: isDark ? 0.16 : 0.13),
                        tint.withValues(alpha: isDark ? 0.26 : 0.2),
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  top: -size * 0.24,
                  left: -size * 0.1,
                  right: -size * 0.1,
                  height: size * 0.74,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: isDark ? 0.18 : 0.5),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: const Alignment(-1.1, -1),
                        end: const Alignment(0.2, 1),
                        colors: [
                          Colors.white.withValues(alpha: isDark ? 0.1 : 0.22),
                          Colors.white.withValues(alpha: 0.02),
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: 0),
                        ],
                        stops: const [0.0, 0.22, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Container(
                    width: size * 0.82,
                    height: size * 0.82,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          tint.withValues(alpha: isDark ? 0.28 : 0.2),
                          tint.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Icon(
                    artwork.icon,
                    color: glyphColor,
                    size: glyphSize,
                    shadows: size < 26
                        ? null
                        : [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: size * 0.08,
                              offset: Offset(0, size * 0.02),
                            ),
                          ],
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: innerRadius,
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : tint.withValues(alpha: 0.18),
                        width: size * 0.012,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class KindFolderIcon extends StatelessWidget {
  const KindFolderIcon({
    required this.icon,
    required this.color,
    this.size = 64,
    super.key,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final brighter = Color.lerp(color, Colors.white, 0.18)!;
    final darker = Color.lerp(color, Colors.black, 0.22)!;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned(
            left: size * 0.14,
            top: 0,
            child: Container(
              width: size * 0.46,
              height: size * 0.16,
              decoration: BoxDecoration(
                color: darker,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(size * 0.06),
                  topRight: Radius.circular(size * 0.06),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(top: size * 0.11),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [brighter, color],
                  ),
                  borderRadius: BorderRadius.circular(size * 0.1),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: size * 0.08,
                      offset: Offset(0, size * 0.03),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(icon, color: Colors.white, size: size * 0.44),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget fileIconForEntry(BuildContext context, FileSystemEntry entry,
    {double size = 40}) {
  if (entry.isFolder) {
    return Icon(
      Icons.folder_rounded,
      size: size,
      color: Theme.of(context).colorScheme.primary,
    );
  }

  return FileTypeArtwork(
    name: entry.name,
    type: entry.type,
    size: size,
  );
}

IconData iconForFileSystemEntryType(FileSystemEntryType type) {
  return switch (type) {
    FileSystemEntryType.folder => Icons.folder_rounded,
    FileSystemEntryType.image => Icons.image_rounded,
    FileSystemEntryType.video => Icons.movie_rounded,
    FileSystemEntryType.audio => Icons.music_note_rounded,
    FileSystemEntryType.document => Icons.description_rounded,
    FileSystemEntryType.archive => Icons.inventory_2_rounded,
    FileSystemEntryType.app => Icons.apps_rounded,
    FileSystemEntryType.other => Icons.insert_drive_file_rounded,
  };
}

IconData iconForFileSystemEntry(FileSystemEntry entry) {
  if (entry.isFolder) {
    return Icons.folder_rounded;
  }
  return fileTypeArtworkForName(entry.name, type: entry.type).icon;
}

Color colorForFileSystemEntry(BuildContext context, FileSystemEntry entry) {
  if (entry.isFolder) {
    return Theme.of(context).colorScheme.primary;
  }
  return fileTypeArtworkForName(entry.name, type: entry.type).color;
}

String detailForFileSystemEntry(FileSystemEntry entry) {
  if (entry.isFolder) {
    return '${entry.childrenCount ?? 0} items';
  }
  return formatBytes(entry.sizeBytes ?? 0);
}

String _extensionFor(String name) {
  final dotIndex = name.lastIndexOf('.');
  if (dotIndex <= 0 || dotIndex == name.length - 1) {
    return '';
  }
  return name.substring(dotIndex + 1).toLowerCase();
}

String typeLabelForFileSystemEntry(FileSystemEntry entry) {
  return switch (entry.type) {
    FileSystemEntryType.folder => 'Folder',
    FileSystemEntryType.image => 'Image',
    FileSystemEntryType.video => 'Video',
    FileSystemEntryType.audio => 'Audio',
    FileSystemEntryType.document => 'Document',
    FileSystemEntryType.archive => 'Archive',
    FileSystemEntryType.app => 'App',
    FileSystemEntryType.other => 'File',
  };
}

String formatFileModifiedAt(DateTime modifiedAt) {
  return modifiedAt.toLocal().toString().split('.').first;
}

class GridEntryVisual extends StatelessWidget {
  const GridEntryVisual({required this.entry, super.key});

  final FileSystemEntry entry;

  @override
  Widget build(BuildContext context) {
    final iconSize = entry.isFolder ? 64.0 : 56.0;
    if (entry.type == FileSystemEntryType.image ||
        entry.type == FileSystemEntryType.video ||
        entry.type == FileSystemEntryType.app) {
      return MediaThumbnail(
        entry: entry,
        fallback: fileIconForEntry(context, entry, size: iconSize),
      );
    }

    return fileIconForEntry(context, entry, size: iconSize);
  }
}

class GridEntryTile extends ConsumerWidget {
  const GridEntryTile({
    required this.entry,
    required this.isSelected,
    required this.isSelectionMode,
    required this.onToggleSelection,
    required this.onOpen,
    this.onExtendSelection,
    this.trailing,
    super.key,
  });

  final FileSystemEntry entry;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback onToggleSelection;
  final VoidCallback? onExtendSelection;
  final VoidCallback? onOpen;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return GlassTile(
      selected: isSelected,
      borderRadius: 14,
      onTap: isSelectionMode
          ? () {
              if (HardwareKeyboard.instance.isShiftPressed &&
                  onExtendSelection != null) {
                onExtendSelection!();
              } else {
                onToggleSelection();
              }
            }
          : onOpen,
      onLongPress: isSelectionMode ? null : onToggleSelection,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
            child: Column(
              children: [
                SizedBox(
                  height: 56,
                  child: Center(child: GridEntryVisual(entry: entry)),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 28,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Text(
                      entry.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                if (!entry.isFolder)
                  SizedBox(
                    height: 16,
                    child: Text(
                      detailForFileSystemEntry(entry),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
              ],
            ),
          ),
          if (isSelectionMode)
            Positioned(
              top: 0,
              left: 0,
              child: Checkbox(
                visualDensity: VisualDensity.compact,
                value: isSelected,
                onChanged: (_) => onToggleSelection(),
              ),
            ),
          if (trailing != null && !isSelectionMode)
            Positioned(
              top: 0,
              right: 0,
              child: trailing!,
            ),
        ],
      ),
    );
  }
}

String formatRelativeDate(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date);
  if (diff.inDays > 365) {
    return '${(diff.inDays / 365).floor()}y ago';
  }
  if (diff.inDays > 30) {
    return '${(diff.inDays / 30).floor()}mo ago';
  }
  if (diff.inDays > 0) {
    return '${diff.inDays}d ago';
  }
  if (diff.inHours > 0) {
    return '${diff.inHours}h ago';
  }
  if (diff.inMinutes > 0) {
    return '${diff.inMinutes}m ago';
  }
  return 'Just now';
}

class FileEntryListTile extends StatelessWidget {
  const FileEntryListTile({
    required this.entry,
    required this.onTap,
    this.onLongPress,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onToggleSelection,
    this.onExtendSelection,
    this.badgeCount,
    this.leading,
    this.trailing,
    super.key,
  });

  final FileSystemEntry entry;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback? onToggleSelection;
  final VoidCallback? onExtendSelection;
  final int? badgeCount;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final showsThumbnail = entry.type == FileSystemEntryType.image ||
        entry.type == FileSystemEntryType.video ||
        entry.type == FileSystemEntryType.app;

    return GlassTile(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      borderRadius: 14,
      selected: isSelected,
      onTap: isSelectionMode
          ? (HardwareKeyboard.instance.isShiftPressed &&
                  onExtendSelection != null
              ? onExtendSelection
              : onToggleSelection)
          : onTap,
      onLongPress: isSelectionMode ? null : (onLongPress ?? onToggleSelection),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          if (isSelectionMode) ...[
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                visualDensity: VisualDensity.compact,
                value: isSelected,
                onChanged: (_) => onToggleSelection?.call(),
              ),
            ),
            const SizedBox(width: 12),
          ],
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: leading != null
                      ? Center(child: leading)
                      : showsThumbnail
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: MediaThumbnail(
                                entry: entry,
                                fallback:
                                    fileIconForEntry(context, entry, size: 56),
                                dimension: 56,
                              ),
                            )
                          : Center(
                              child: fileIconForEntry(
                                context,
                                entry,
                                size: 52,
                              ),
                            ),
                ),
                if (badgeCount != null)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      constraints:
                          const BoxConstraints(minWidth: 18, minHeight: 18),
                      child: Text(
                        formatCount(badgeCount!),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colorScheme.onPrimary,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  _buildSubtitle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 4),
            trailing!,
          ],
        ],
      ),
    );
  }

  String _buildSubtitle() {
    final date = formatRelativeDate(entry.modifiedAt);
    if (entry.isFolder) {
      final count = entry.childrenCount;
      if (count != null && count > 0) {
        return '${formatItemCount(count)} \u00b7 $date';
      }
      return date;
    }
    final size = formatBytes(entry.sizeBytes ?? 0);
    if (size.isNotEmpty) {
      return '$size \u00b7 $date';
    }
    return date;
  }
}
