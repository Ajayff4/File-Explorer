import 'dart:async';

import 'package:file_explorer/features/encryption/presentation/vault_lock_gate.dart';
import 'package:file_explorer/features/settings/data/repositories/in_memory_settings_store.dart';
import 'package:file_explorer/features/settings/data/repositories/settings_store_provider.dart';
import 'package:file_explorer/features/settings/domain/entities/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _authenticationChannel = MethodChannel(
  'com.ajayff4.fileexplorer/app_lock',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_authenticationChannel, null);
  });

  testWidgets('does not show encrypted files until authentication succeeds',
      (tester) async {
    final settingsStore = InMemorySettingsStore();
    await settingsStore.saveBool(SettingKey.vaultProtectionEnabled, true);
    final authenticationResult = Completer<bool>();
    var authenticationCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_authenticationChannel, (_) {
      authenticationCalls++;
      return authenticationResult.future;
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsStoreProvider.overrideWithValue(settingsStore),
        ],
        child: const MaterialApp(
          home: VaultLockGate(child: Text('Encrypted file list')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(authenticationCalls, 1);
    expect(find.text('Encrypted file list'), findsNothing);

    authenticationResult.complete(true);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Encrypted file list'), findsOneWidget);
  });

  testWidgets('canceled authentication does not trap the user in the vault',
      (tester) async {
    final settingsStore = InMemorySettingsStore();
    await settingsStore.saveBool(SettingKey.vaultProtectionEnabled, true);
    var authenticationCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_authenticationChannel, (_) async {
      authenticationCalls++;
      return false;
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsStoreProvider.overrideWithValue(settingsStore),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VaultLockGate(
                      child: Text('Encrypted file list'),
                    ),
                  ),
                ),
                child: const Text('Open vault'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open vault'));
    await tester.pumpAndSettle();

    expect(authenticationCalls, 1);
    expect(find.text('Authentication was canceled'), findsOneWidget);
    expect(find.text('Encrypted file list'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(authenticationCalls, 1);

    await tester.tap(find.widgetWithText(TextButton, 'Back'));
    await tester.pumpAndSettle();
    expect(find.text('Open vault'), findsOneWidget);
  });
}