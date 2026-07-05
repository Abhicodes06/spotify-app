import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/providers.dart';
import '../../screens/admin/admin_dashboard_screen.dart';
import '../../screens/settings/user_app_details_screen.dart';
import '../../screens/splash_screen.dart';
import '../../widgets/safe_network_image.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final settingsAsync = ref.watch(appSettingsProvider);
    final uid = ref.watch(uidProvider);

    final appDisplayName =
        settingsAsync.value?.appName.trim().isNotEmpty == true
            ? settingsAsync.value!.appName
            : 'SoundWave curated';

    return ListView(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.paddingOf(context).bottom + 140,
      ),
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 54,
              backgroundColor: AppColors.surfaceElevated,
              child: ClipOval(
                child: profile.maybeWhen(
                  data: (u) => SafeNetworkImage(url: u?.photoUrl ?? ''),
                  orElse: () => const Icon(Icons.person, size: 48),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: profile.when(
                data: (u) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      u?.name ?? 'Listener',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      u?.email ?? uid ?? '',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                loading: () => const CircularProgressIndicator(),
                error: (e, _) => Text('$e'),
              ),
            ),
          ],
        ),
        profile.maybeWhen(
          data: (u) {
            if (u?.isAdmin != true) return const SizedBox(height: 10);
            return Column(
              children: [
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: AppColors.accent.withValues(alpha: .12),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: .45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: AppColors.accent),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Curator privileges active',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const AdminDashboardScreen(),
                            ),
                          );
                        },
                        child: const Text('Open dashboard'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
          orElse: () => const SizedBox.shrink(),
        ),
        const SizedBox(height: 24),
        _tile(
          Icons.edit_rounded,
          'Edit profile',
          subtitle: 'Name & avatar URL',
          onTap: () async {
            final nameCtrl = TextEditingController(
              text: profile.maybeWhen(data: (u) => u?.name, orElse: () => null) ??
                  '',
            );
            final photoCtrl = TextEditingController(
              text:
                  profile.maybeWhen(data: (u) => u?.photoUrl, orElse: () => null) ??
                      '',
            );
            if (!context.mounted) return;
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) {
                return AlertDialog(
                  title: const Text('Update profile'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(labelText: 'Name'),
                        ),
                        TextField(
                          controller: photoCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Photo URL (https)',
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Save'),
                    ),
                  ],
                );
              },
            );
            final u = uid;
            if (ok == true && u != null) {
              await ref.read(authServiceProvider).updateProfile(
                    uid: u,
                    name: nameCtrl.text.trim(),
                    photoUrl: photoCtrl.text.trim(),
                  );
              ref.invalidate(userProfileProvider);
            }
            nameCtrl.dispose();
            photoCtrl.dispose();
          },
        ),
        _tile(
          Icons.settings_rounded,
          'Experience',
          subtitle: appDisplayName,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const UserAppDetailsScreen(),
              ),
            );
          },
        ),
        profile.maybeWhen(
          data: (u) {
            if (u?.isAdmin != true) return const SizedBox.shrink();
            return _tile(
              Icons.manage_accounts_rounded,
              'Administrative cockpit',
              subtitle: null,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const AdminDashboardScreen(),
                  ),
                );
              },
            );
          },
          orElse: () => const SizedBox.shrink(),
        ),
        const Divider(height: 34, color: AppColors.divider),
        _tile(
          Icons.logout_rounded,
          'Logout',
          subtitle: '',
          onTap: () async {
            await ref.read(authServiceProvider).signOut();
            if (context.mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(
                    builder: (_) => const SplashScreen()),
                (_) => false,
              );
            }
          },
        ),
        const SizedBox(height: 48),
      ],
    );
  }

  Widget _tile(
    IconData icon,
    String label, {
    String? subtitle,
    required VoidCallback onTap,
  }) {
    final sub = subtitle;
    return ListTile(
      contentPadding:
          EdgeInsets.zero + const EdgeInsets.symmetric(vertical: 10),
      leading: CircleAvatar(
        backgroundColor: AppColors.surfaceElevated,
        foregroundColor: Colors.white,
        child: Icon(icon),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: sub == null || sub.isEmpty
          ? null
          : Text(
              sub,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
