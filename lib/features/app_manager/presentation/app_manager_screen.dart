import 'dart:convert';

import 'package:file_explorer/app/router/app_router.dart';
import 'package:file_explorer/features/explorer/domain/entities/file_system_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class AppManagerScreen extends StatefulWidget {
  const AppManagerScreen({super.key});

  @override
  State<AppManagerScreen> createState() => _AppManagerScreenState();

  static const _channel = MethodChannel(
    'com.ajayff4.fileexplorer/app_manager',
  );
}

class _InstalledApp {
  const _InstalledApp({
    required this.packageName,
    required this.label,
    required this.versionName,
    required this.versionCode,
    required this.targetSdk,
    required this.sourceDir,
    required this.size,
    required this.system,
    required this.signMd5,
    required this.iconBase64,
  });

  factory _InstalledApp.fromMap(Map<Object?, Object?> map) {
    return _InstalledApp(
      packageName: map['packageName'] as String? ?? '',
      label: map['label'] as String? ?? 'Unknown',
      versionName: map['versionName'] as String? ?? '',
      versionCode: (map['versionCode'] as num?)?.toInt() ?? 0,
      targetSdk: (map['targetSdk'] as num?)?.toInt() ?? 0,
      sourceDir: map['sourceDir'] as String? ?? '',
      size: (map['size'] as num?)?.toInt() ?? 0,
      system: map['system'] as bool? ?? false,
      signMd5: map['signMd5'] as String? ?? '',
      iconBase64: '',
    );
  }

  final String packageName;
  final String label;
  final String versionName;
  final int versionCode;
  final int targetSdk;
  final String sourceDir;
  final int size;
  final bool system;
  final String signMd5;
  final String iconBase64;
}

class _AppManagerScreenState extends State<AppManagerScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;
  var _loading = true;
  var _apps = <_InstalledApp>[];
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppManagerScreen._channel.setMethodCallHandler((call) async {
      if (call.method == 'onPackageChanged' && mounted) {
        await _load(showLoading: false);
      }
    });
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppManagerScreen._channel.setMethodCallHandler(null);
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _load(showLoading: false);
    }
  }

  Future<void> _load({bool showLoading = true}) async {
    setState(() {
      if (showLoading) _loading = true;
      _error = null;
    });
    try {
      final raw = await AppManagerScreen._channel.invokeMethod<List<Object?>>(
        'listApps',
      );
      final apps = (raw ?? const <Object?>[])
          .whereType<Map<Object?, Object?>>()
          .map(_InstalledApp.fromMap)
          .toList();
      apps.sort(
        (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
      );
      if (mounted) setState(() => _apps = apps);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<_InstalledApp> get _filteredApps {
    if (_tabController.index == 1) {
      return _apps.where((app) => !app.system).toList();
    }
    if (_tabController.index == 2) {
      return _apps.where((app) => app.system).toList();
    }
    return _apps;
  }

  final _iconCache = <String, Uint8List>{};

  Uint8List? _icon(_InstalledApp app) {
    final cached = _iconCache[app.packageName];
    if (cached != null) return cached;
    _loadIcon(app);
    if (app.iconBase64.isEmpty) return null;
    try {
      return base64Decode(app.iconBase64);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadIcon(_InstalledApp app) async {
    if (_iconCache.containsKey(app.packageName)) return;
    try {
      final base64 = await AppManagerScreen._channel.invokeMethod<String>(
        'getAppIcon',
        {'packageName': app.packageName},
      );
      if (!mounted || base64 == null || base64.isEmpty) return;
      setState(() => _iconCache[app.packageName] = base64Decode(base64));
    } catch (_) {}
  }

  String _size(int bytes) {
    if (bytes <= 0) return 'Unknown';
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    return '${value.toStringAsFixed(value >= 10 ? 0 : 1)} ${units[unit]}';
  }

  Future<void> _openApp(_InstalledApp app) async {
    final launched = await AppManagerScreen._channel.invokeMethod<bool>(
      'launchApp',
      {'packageName': app.packageName},
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(launched == true
              ? 'Opening ${app.label}'
              : 'Could not open ${app.label}')),
    );
  }

  Future<void> _viewProperties(_InstalledApp app) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            if (_icon(app) case final icon?)
              Image.memory(icon, width: 44, height: 44)
            else
              const Icon(Icons.android_rounded, size: 44),
            const SizedBox(width: 12),
            Expanded(child: Text(app.label)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _Property('Version', '${app.versionName} (${app.versionCode})'),
              _Property('Size', _size(app.size)),
              _Property('Package name', app.packageName),
              _Property('Target SDK', '${app.targetSdk}'),
              if (app.signMd5.isNotEmpty) _Property('Sign MD5', app.signMd5),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              final entry = FileSystemEntry(
                name: 'base.apk',
                path: app.sourceDir,
                type: FileSystemEntryType.app,
                modifiedAt: DateTime.now(),
                sizeBytes: app.size,
              );
              context.push(AppRoutes.archiveViewer, extra: entry);
            },
            child: const Text('View APK content'),
          ),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => _openApp(app), child: const Text('Open')),
        ],
      ),
    );
  }

  Future<void> _backupApp(_InstalledApp app) async {
    try {
      final result =
          await AppManagerScreen._channel.invokeMethod<Map<Object?, Object?>>(
        'backupApp',
        {'packageName': app.packageName},
      );
      if (!mounted) return;
      final path = result?['path'] as String?;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                path == null ? 'APK backup failed' : 'Backed up to $path')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('APK backup failed: $error')),
      );
    }
  }

  Future<void> _uninstallApp(_InstalledApp app) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Uninstall ${app.label}?'),
        content: const Text('The app and all of its data may be removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Uninstall')),
        ],
      ),
    );
    if (confirm != true) return;
    await AppManagerScreen._channel.invokeMethod<void>(
      'uninstallApp',
      {'packageName': app.packageName},
    );

    for (final delay in const [600, 1500, 3500]) {
      await Future<void>.delayed(Duration(milliseconds: delay));
      if (!mounted) return;
      await _load(showLoading: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Manager'),
        bottom: TabBar(
          controller: _tabController,
          onTap: (_) => setState(() {}),
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'User'),
            Tab(text: 'System')
          ],
        ),
        actions: [
          IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh')
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _filteredApps.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 220),
                            Icon(Icons.apps_rounded, size: 48),
                            SizedBox(height: 12),
                            Text('No apps found', textAlign: TextAlign.center),
                          ],
                        )
                      : ListView.builder(
                          itemCount: _filteredApps.length,
                          itemBuilder: (context, index) {
                            final app = _filteredApps[index];
                            final icon = _icon(app);
                            return ListTile(
                              leading: icon == null
                                  ? const CircleAvatar(
                                      child: Icon(Icons.android_rounded))
                                  : Image.memory(icon, width: 44, height: 44),
                              title: Text(app.label),
                              subtitle: Text(app.packageName),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) async {
                                  if (value == 'open') {
                                    await _openApp(app);
                                  }
                                  if (value == 'properties') {
                                    await _viewProperties(app);
                                  }
                                  if (value == 'backup') {
                                    await _backupApp(app);
                                  }
                                  if (value == 'uninstall') {
                                    await _uninstallApp(app);
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                      value: 'open', child: Text('Open')),
                                  const PopupMenuItem(
                                      value: 'properties',
                                      child: Text('Properties')),
                                  const PopupMenuItem(
                                      value: 'backup',
                                      child: Text('Backup APK')),
                                  if (!app.system)
                                    const PopupMenuItem(
                                        value: 'uninstall',
                                        child: Text('Uninstall')),
                                ],
                              ),
                              onTap: () => _viewProperties(app),
                            );
                          },
                        ),
                ),
    );
  }
}

class _Property extends StatelessWidget {
  const _Property(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 2),
          SelectableText(value),
        ],
      ),
    );
  }
}
