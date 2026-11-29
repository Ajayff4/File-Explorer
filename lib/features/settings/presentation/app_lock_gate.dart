import 'dart:async';
import 'dart:io';

import 'package:file_explorer/features/settings/presentation/controllers/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({required this.child, super.key});

  final Widget child;

  static Future<bool>? _pendingAuthentication;

  static bool get credentialPromptInProgress => _pendingAuthentication != null;

  static Future<bool> authenticate() {
    final pending = _pendingAuthentication;
    if (pending != null) return pending;

    final authentication = _authenticateDeviceCredential();
    _pendingAuthentication = authentication;
    return authentication.whenComplete(() {
      if (identical(_pendingAuthentication, authentication)) {
        _pendingAuthentication = null;
      }
    });
  }

  static Future<bool> _authenticateDeviceCredential() async {
    try {
      final result = await const MethodChannel(
        'com.ajayff4.fileexplorer/app_lock',
      ).invokeMethod<bool>('confirmDeviceCredential');
      return result == true;
    } catch (_) {
      return false;
    }
  }

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _unlocked = true;
  bool _authInProgress = false;
  bool _enabled = false;
  bool _initialSettingsLoaded = false;
  bool _startupAuthScheduled = false;
  bool _wasInBackground = false;
  ProviderSubscription<SettingsState>? _settingsSubscription;
  Timer? _startupFallback;
  bool _permissionRoutineStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startupFallback = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || _initialSettingsLoaded) return;
      setState(() {
        _initialSettingsLoaded = true;
        _enabled = false;
        _unlocked = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_ensureStartupPermissions());
      });
    });
    _settingsSubscription = ref.listenManual<SettingsState>(
      settingsControllerProvider,
      (previous, next) {
        if (!next.isLoading) {
          _syncProtection(next.settings.appProtectionEnabled);
        }
      },
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _startupFallback?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _settingsSubscription?.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (_authInProgress || AppLockGate.credentialPromptInProgress) {
        return;
      }
      _wasInBackground = true;
      if (_enabled && !_unlocked) {
        return;
      }
      if (_enabled) {
        setState(() => _unlocked = false);
      }
      return;
    }

    if (state == AppLifecycleState.resumed &&
        _enabled &&
        _wasInBackground &&
        !_authInProgress &&
        !_unlocked) {
      _wasInBackground = false;
      _authenticate();
    } else if (state == AppLifecycleState.resumed) {
      _wasInBackground = false;
    }
  }

  void _syncProtection(bool enabled) {
    if (!mounted) return;

    if (!_initialSettingsLoaded) {
      _startupFallback?.cancel();
      _initialSettingsLoaded = true;
      _enabled = enabled;
      if (enabled) {
        setState(() => _unlocked = false);
        if (!_startupAuthScheduled) {
          _startupAuthScheduled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _authenticate();
          });
        }
      } else {
        setState(() => _unlocked = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_ensureStartupPermissions());
        });
      }
      return;
    }

    final changed = _enabled != enabled;
    _enabled = enabled;
    if (!enabled) {
      setState(() => _unlocked = true);
      return;
    }

    // Enabling requires a confirmation prompt in Settings. Keep this session
    // unlocked and let startup/resume perform the normal lock gate.
    if (changed) {
      setState(() => _unlocked = true);
    }
  }

  Future<void> _authenticate() async {
    if (!mounted || _authInProgress || !_enabled) return;
    setState(() => _authInProgress = true);
    final success = await AppLockGate.authenticate();
    if (!mounted) return;
    setState(() {
      _authInProgress = false;
      _unlocked = success;
    });
    if (success) {
      unawaited(_ensureStartupPermissions());
    }
  }

  Future<void> _ensureStartupPermissions() async {
    if (!mounted || _permissionRoutineStarted) return;
    if (!Platform.isAndroid) return;
    _permissionRoutineStarted = true;

    final allFiles = await Permission.manageExternalStorage.status;
    if (!allFiles.isGranted) {
      await Permission.manageExternalStorage.request();
    }

    await Future.wait([
      Permission.photos.request(),
      Permission.videos.request(),
      Permission.audio.request(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialSettingsLoaded) {
      return const Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: Color(0xFF09070C),
          child: SizedBox.expand(),
        ),
      );
    }

    if (_enabled && !_unlocked) {
      return const Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: Color(0xFF09070C),
          child: SizedBox.expand(),
        ),
      );
    }
    return widget.child;
  }
}
