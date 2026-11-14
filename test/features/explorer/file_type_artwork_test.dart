import 'package:file_explorer/features/explorer/domain/entities/file_system_entry.dart';
import 'package:file_explorer/features/explorer/presentation/widgets/file_entry_visuals.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps office documents to their file-type icons', () {
    expect(
      fileTypeArtworkForName('report.pdf').icon,
      TablerIcons.file_type_pdf,
    );
    expect(
      fileTypeArtworkForName('notes.doc').icon,
      TablerIcons.file_type_doc,
    );
    expect(
      fileTypeArtworkForName('notes.docx').icon,
      TablerIcons.file_type_docx,
    );
    expect(
      fileTypeArtworkForName('budget.xlsx').icon,
      TablerIcons.file_type_xls,
    );
    expect(
      fileTypeArtworkForName('pitch.pptx').icon,
      TablerIcons.file_type_ppt,
    );
    expect(
      fileTypeArtworkForName('readme.txt').icon,
      TablerIcons.file_type_txt,
    );
    expect(
      fileTypeArtworkForName('data.csv').icon,
      TablerIcons.file_type_csv,
    );

    expect(
      fileTypeArtworkForName('notes.docx').color,
      FileEntryColors.word,
    );
    expect(
      fileTypeArtworkForName('budget.xlsx').color,
      FileEntryColors.excel,
    );
    expect(
      fileTypeArtworkForName('pitch.pptx').color,
      FileEntryColors.powerpoint,
    );
  });

  test('maps languages to their own icons and colors', () {
    expect(
      fileTypeArtworkForName('app.js').icon,
      TablerIcons.file_type_js,
    );
    expect(
      fileTypeArtworkForName('app.ts').icon,
      TablerIcons.file_type_ts,
    );
    expect(
      fileTypeArtworkForName('app.jsx').icon,
      TablerIcons.file_type_jsx,
    );
    expect(
      fileTypeArtworkForName('app.tsx').icon,
      TablerIcons.file_type_tsx,
    );
    expect(
      fileTypeArtworkForName('main.py').icon,
      TablerIcons.brand_python,
    );
    expect(
      fileTypeArtworkForName('Main.java').icon,
      TablerIcons.coffee,
    );
    expect(
      fileTypeArtworkForName('Main.kt').icon,
      TablerIcons.brand_kotlin,
    );
    expect(
      fileTypeArtworkForName('main.cpp').icon,
      TablerIcons.brand_cpp,
    );
    expect(
      fileTypeArtworkForName('Program.cs').icon,
      TablerIcons.hash,
    );
    expect(
      fileTypeArtworkForName('main.go').icon,
      TablerIcons.brand_golang,
    );
    expect(
      fileTypeArtworkForName('main.rs').icon,
      TablerIcons.brand_rust,
    );
    expect(
      fileTypeArtworkForName('main.swift').icon,
      TablerIcons.brand_swift,
    );
    expect(
      fileTypeArtworkForName('index.php').icon,
      TablerIcons.file_type_php,
    );
    expect(
      fileTypeArtworkForName('app.rb').icon,
      TablerIcons.diamond,
    );
    expect(
      fileTypeArtworkForName('init.lua').icon,
      TablerIcons.moon,
    );
    expect(
      fileTypeArtworkForName('analysis.r').icon,
      TablerIcons.letter_r,
    );
    expect(
      fileTypeArtworkForName('run.sh').icon,
      TablerIcons.terminal,
    );
    expect(
      fileTypeArtworkForName('schema.sql').icon,
      TablerIcons.file_type_sql,
    );
    expect(
      fileTypeArtworkForName('main.dart').icon,
      TablerIcons.brand_flutter,
    );

    expect(
      fileTypeArtworkForName('app.js').color,
      FileEntryColors.javascript,
    );
    expect(
      fileTypeArtworkForName('main.py').color,
      FileEntryColors.python,
    );
    expect(
      fileTypeArtworkForName('main.dart').color,
      FileEntryColors.dart,
    );
  });

  test('maps archives, media and data to recognizable icons', () {
    expect(
      fileTypeArtworkForName('bundle.zip').icon,
      TablerIcons.file_type_zip,
    );
    expect(
      fileTypeArtworkForName('bundle.7z').icon,
      TablerIcons.file_zip,
    );
    expect(
      fileTypeArtworkForName('clip.mp4').icon,
      TablerIcons.movie,
    );
    expect(
      fileTypeArtworkForName('song.mp3').icon,
      TablerIcons.music,
    );
    expect(
      fileTypeArtworkForName('photo.webp').icon,
      TablerIcons.photo,
    );
    expect(
      fileTypeArtworkForName('photo.png').icon,
      TablerIcons.file_type_png,
    );
    expect(
      fileTypeArtworkForName('app.apk').icon,
      TablerIcons.brand_android,
    );
    expect(
      fileTypeArtworkForName('book.epub').icon,
      TablerIcons.book_2,
    );
    expect(
      fileTypeArtworkForName('data.json').icon,
      TablerIcons.json,
    );
  });

  test('falls back to the entry type for unknown extensions', () {
    expect(
      fileTypeArtworkForName(
        'clip.unknown',
        type: FileSystemEntryType.video,
      ).icon,
      TablerIcons.movie,
    );
    expect(
      fileTypeArtworkForName(
        'file.mystery',
        type: FileSystemEntryType.document,
      ).icon,
      TablerIcons.file_description,
    );
    expect(
      fileTypeArtworkForName('file.mystery').icon,
      TablerIcons.file_unknown,
    );
  });

  testWidgets('renders file-type artwork', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              FileTypeArtwork(name: 'report.pdf', size: 56),
              FileTypeArtwork(name: 'notes.docx', size: 56),
              FileTypeArtwork(name: 'budget.xlsx', size: 56),
              FileTypeArtwork(name: 'pitch.pptx', size: 56),
              FileTypeArtwork(name: 'readme.txt', size: 56),
              FileTypeArtwork(name: 'main.dart', size: 56),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(TablerIcons.file_type_pdf), findsOneWidget);
    expect(find.byIcon(TablerIcons.file_type_docx), findsOneWidget);
    expect(find.byIcon(TablerIcons.file_type_xls), findsOneWidget);
    expect(find.byIcon(TablerIcons.file_type_ppt), findsOneWidget);
    expect(find.byIcon(TablerIcons.file_type_txt), findsOneWidget);
    expect(find.byIcon(TablerIcons.brand_flutter), findsOneWidget);
  });

  testWidgets('renders artwork at very small sizes', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FileTypeArtwork(name: 'report.pdf', size: 20),
        ),
      ),
    );

    expect(find.byIcon(TablerIcons.file_type_pdf), findsOneWidget);
  });

  testWidgets('list tiles keep folders as folder icons', (tester) async {
    final folder = FileSystemEntry(
      name: 'Documents',
      path: '/Documents',
      type: FileSystemEntryType.folder,
      modifiedAt: DateTime(2026),
      childrenCount: 3,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FileEntryListTile(entry: folder, onTap: () {}),
        ),
      ),
    );

    expect(find.byIcon(Icons.folder_rounded), findsOneWidget);
    expect(find.byIcon(TablerIcons.file_unknown), findsNothing);
  });

  testWidgets('fileIconForEntry keeps folders as folder icons', (tester) async {
    final folder = FileSystemEntry(
      name: 'Documents',
      path: '/Documents',
      type: FileSystemEntryType.folder,
      modifiedAt: DateTime(2026),
    );
    final file = FileSystemEntry(
      name: 'report.pdf',
      path: '/report.pdf',
      type: FileSystemEntryType.document,
      modifiedAt: DateTime(2026),
      sizeBytes: 100,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return Column(
                children: [
                  fileIconForEntry(context, folder),
                  fileIconForEntry(context, file, size: 56),
                ],
              );
            },
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.folder_rounded), findsOneWidget);
    expect(find.byIcon(TablerIcons.file_type_pdf), findsOneWidget);
  });
}
