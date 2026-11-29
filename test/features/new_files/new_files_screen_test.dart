import 'package:file_explorer/features/media/data/platform/media_store_platform.dart';
import 'package:file_explorer/features/new_files/data/new_files_repository.dart';
import 'package:file_explorer/features/new_files/domain/entities/new_file_activity.dart';
import 'package:file_explorer/features/new_files/presentation/new_files_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNewFilesRepository extends NewFilesRepository {
  _FakeNewFilesRepository(this.items) : super(const MediaStorePlatform());

  final List<NewFileActivity> items;

  @override
  Future<List<NewFileActivity>> loadNewFiles() async => items;
}

void main() {
  testWidgets('shows recent files grouped under their source folder',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final item = NewFileActivity(
      path: '/storage/emulated/0/Download/report.pdf',
      name: 'report.pdf',
      sizeBytes: 1024,
      addedAt: DateTime.now().subtract(const Duration(minutes: 10)),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          newFilesRepositoryProvider.overrideWithValue(
            _FakeNewFilesRepository([item]),
          ),
        ],
        child: const MaterialApp(home: NewFilesScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('New Files'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('1 document from Download'), findsOneWidget);
    expect(find.text('/storage/emulated/0/Download'), findsOneWidget);
  });
}
