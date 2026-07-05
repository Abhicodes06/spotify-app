import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/collections.dart';
import '../../core/theme/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/providers.dart';

class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(adminUsersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Listener directory')),
      body: users.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('$e'),
        data: (list) => ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1, color: AppColors.divider),
          itemBuilder: (_, i) => _tile(context, ref, list[i]),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, UserModel user) {
    return ListTile(
      title: Text(user.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(user.email),
          Chip(
            backgroundColor:
                user.isAdmin ? AppColors.accent.withValues(alpha: .2) : null,
            label:
                Text(user.isAdmin ? 'Admin' : 'Listener', style: TextStyle(fontSize: 11)),
          ),
          if (user.isBlocked)
            Text(
              'Blocked',
              style: TextStyle(color: Colors.redAccent.shade200),
            ),
        ],
      ),
      isThreeLine: true,
      trailing: PopupMenuButton<String>(
        onSelected: (v) async {
          final fs = ref.read(firestoreServiceProvider);

          switch (v) {
            case 'block':
              await fs.setUserBlocked(user.id, !user.isBlocked);
              break;
            case 'promote':
              await fs.setUserRole(
                user.id,
                user.role == UserRoles.admin ? UserRoles.user : UserRoles.admin,
              );
              break;
          }
          ref.invalidate(adminUsersProvider);
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'block', child: Text('Toggle block')),
          PopupMenuItem(value: 'promote', child: Text('Toggle curator role')),
        ],
      ),
    );
  }
}
