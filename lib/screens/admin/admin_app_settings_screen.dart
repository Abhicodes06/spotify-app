import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_settings_model.dart';
import '../../providers/providers.dart';

class AdminAppSettingsScreen extends ConsumerStatefulWidget {
  const AdminAppSettingsScreen({super.key});

  @override
  ConsumerState<AdminAppSettingsScreen> createState() =>
      _AdminAppSettingsScreenState();
}

class _AdminAppSettingsScreenState
    extends ConsumerState<AdminAppSettingsScreen> {
  final _appName = TextEditingController();
  final _banner = TextEditingController();
  final _premium = TextEditingController();

  bool _maintenance = false;
  bool _loaded = false;
  bool _loading = false;

  @override
  void dispose() {
    _appName.dispose();
    _banner.dispose();
    _premium.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final snapshot =
        await ref.read(firestoreServiceProvider).appSettingsStream().first;
    final s =
        snapshot ?? AppSettingsModel(appName: '', bannerImageUrl: '', premiumMessage: '');
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _appName.text = s.appName;
      _banner.text = s.bannerImageUrl;
      _premium.text = s.premiumMessage;
      _maintenance = s.maintenanceMode;
    });
  }

  Future<void> _save() async {
    final model = AppSettingsModel(
      appName: _appName.text.trim(),
      bannerImageUrl: _banner.text.trim(),
      premiumMessage: _premium.text.trim(),
      maintenanceMode: _maintenance,
    );
    await ref.read(firestoreServiceProvider).saveAppSettings(model);
    ref.invalidate(appSettingsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings broadcast to devices')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded && !_loading) {
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _bootstrap();
      });
    }

    if (!_loaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Ambient configuration')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _save,
        icon: const Icon(Icons.save_rounded),
        label: const Text('Publish'),
      ),
      body: ListView(
        padding:
            EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.paddingOf(context).bottom + 90),
        children: [
          TextField(
            controller: _appName,
            decoration:
                const InputDecoration(labelText: 'appSettings.appName'),
          ),
          TextField(
            controller: _banner,
            decoration: const InputDecoration(
              labelText: 'bannerImageUrl',
            ),
          ),
          TextField(
            controller: _premium,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'premiumMessage',
            ),
          ),
          SwitchListTile(
            title: const Text('maintenanceMode'),
            subtitle: const Text('Non-admin logins halted at Splash'),
            value: _maintenance,
            onChanged: (v) => setState(() => _maintenance = v),
          ),
          const SizedBox(height: 26),
          const Text(
            'Paste HTTPS-backed artwork URLs (Firebase Storage, CloudFront, Bunny CDN, …). Streaming audio URLs go on each song document.',
          ),
        ],
      ),
    );
  }
}
