import 'dart:async';

import 'package:file_explorer/features/settings/presentation/app_lock_gate.dart';
import 'package:file_explorer/features/settings/presentation/controllers/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class VaultLockGate extends ConsumerStatefulWidget {
  const VaultLockGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<VaultLockGate> createState() => _VaultLockGateState();
}

class _VaultLockGateState extends ConsumerState<VaultLockGate>
    with WidgetsBindingObserver {
  bool _authenticated = false;
  bool _authInProgress = false;
  bool _authFailed = false;
  bool _protectionEnabled = false;
  bool _automaticAuthenticationScheduled = false;
  bool _relockOnResume = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_protectionEnabled) return;
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (_authInProgress) return;
      if (_authenticated) {
        setState(() {
          _authenticated = false;
          _automaticAuthenticationScheduled = false;
          _relockOnResume = true;
        });
      }
    } else if (state == AppLifecycleState.resumed &&
        _relockOnResume &&
        !_authInProgress) {
      _relockOnResume = false;
      _scheduleAuthentication();
    }
  }

  void _scheduleAuthentication() {
    if (_authInProgress || _automaticAuthenticationScheduled) return;
    _automaticAuthenticationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_authenticated && !_authInProgress) {
        unawaited(_authenticate());
      }
    });
  }

  Future<void> _authenticate() async {
    if (!mounted || _authInProgress) return;
    setState(() {
      _authInProgress = true;
      _authFailed = false;
    });
    final success = await AppLockGate.authenticate();
    if (!mounted) return;
    setState(() {
      _authInProgress = false;
      _authenticated = success;
      _authFailed = !success;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settingsState = ref.watch(settingsControllerProvider);
    if (settingsState.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final protectionEnabled = settingsState.settings.vaultProtectionEnabled;
    if (!protectionEnabled) {
      _protectionEnabled = false;
      _authenticated = true;
      _automaticAuthenticationScheduled = false;
      _relockOnResume = false;
      return widget.child;
    }
    if (!_protectionEnabled) {
      _protectionEnabled = true;
      _authenticated = false;
    }

    if (_authenticated) return widget.child;
    if (!_authInProgress) _scheduleAuthentication();

    return Scaffold(
      appBar: AppBar(title: const Text('Encrypted files locked')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 44),
              const SizedBox(height: 12),
              Text(
                _authInProgress
                    ? 'Authenticate to view encrypted files'
                    : _authFailed
                        ? 'Authentication was canceled'
                        : 'Authenticate to view encrypted files',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (_authInProgress)
                const CircularProgressIndicator()
              else ...[
                FilledButton.icon(
                  onPressed: _authenticate,
                  icon: const Icon(Icons.fingerprint_rounded),
                  label: const Text('Unlock'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Back'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
