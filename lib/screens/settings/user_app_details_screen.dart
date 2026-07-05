import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/providers.dart';
import '../../widgets/safe_network_image.dart';

/// Read-only view of Firebase `appSettings` for listeners.
class UserAppDetailsScreen extends ConsumerWidget {
  const UserAppDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(appSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Experience'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Could not load settings\n$e'),
          data: (s) {
            if (s == null) {
              return const Text('Administrators still tuning the knobs.');
            }
            return ListView(
              children: [
                Text(
                  s.appName.trim().isEmpty ? 'SoundWave' : s.appName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 10),
                if (s.premiumMessage.trim().isNotEmpty)
                  Text(
                    s.premiumMessage,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: AppColors.textSecondary, height: 1.35),
                  ),
                if (s.bannerImageUrl.trim().isNotEmpty) ...[
                  const SizedBox(height: 22),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 16 / 7,
                      child: SafeNetworkImage(url: s.bannerImageUrl),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
