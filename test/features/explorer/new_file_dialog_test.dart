import 'package:file_explorer/features/explorer/presentation/widgets/new_file_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('applies a text-type preset to the file name', (tester) async {
    String? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  result = await showNewFileDialog(
                    context: context,
                    defaultName: 'untitled',
                    showTypePresets: true,
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'app');
    await tester.tap(find.widgetWithText(ActionChip, '.tsx'));
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'app.tsx');

    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(result, 'app.tsx');
  });

  testWidgets('accepts an arbitrary extension', (tester) async {
    String? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  result = await showNewFileDialog(
                    context: context,
                    defaultName: 'untitled',
                    showTypePresets: true,
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'data.custom');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(result, 'data.custom');
  });

  testWidgets('rejects path separators in the file name', (tester) async {
    String? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  result = await showNewFileDialog(
                    context: context,
                    defaultName: 'untitled',
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'bad/name.tsx');
    await tester.tap(find.text('Create'));
    await tester.pump();

    expect(result, isNull);
    expect(find.text(r'Name cannot contain / or \'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('fits the preset dialog at a narrow phone width', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () {
                  showNewFileDialog(
                    context: context,
                    defaultName: 'untitled',
                    showTypePresets: true,
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Common text types'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, '.tsx'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
