import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../models/category_model.dart';
import '../../providers/providers.dart';

class AdminCategoriesScreen extends ConsumerWidget {
  const AdminCategoriesScreen({super.key});

  Future<void> _editor(
    BuildContext context,
    WidgetRef ref, {
    CategoryModel? category,
  }) async {
    final name = TextEditingController(text: category?.name ?? '');
    final img = TextEditingController(text: category?.imageUrl ?? '');
    var active = category?.isActive ?? true;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setS) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
            top: 10,
            left: 22,
            right: 22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                category == null ? 'Add category' : 'Edit category',
                style:
                    Theme.of(ctx2).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 16),
              TextField(controller: name, decoration: const InputDecoration(labelText: 'name')),
              TextField(controller: img, decoration: const InputDecoration(labelText: 'imageUrl')),
              SwitchListTile(
                activeThumbColor: AppColors.accent,
                title: const Text('Active'),
                value: active,
                onChanged: (v) => setS(() => active = v),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      if (ok == true && context.mounted) {
        final fs = ref.read(firestoreServiceProvider);
        if (category == null) {
          await fs.createCategory({
            'name': name.text.trim(),
            'imageUrl': img.text.trim(),
            'isActive': active,
          });
        } else {
          await fs.updateCategory(category.id, {
            'name': name.text.trim(),
            'imageUrl': img.text.trim(),
            'isActive': active,
          });
        }
        ref.invalidate(adminCategoriesProvider);
        ref.invalidate(categoriesProvider);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Category saved')),
          );
        }
      }
    } finally {
      name.dispose();
      img.dispose();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(adminCategoriesProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.black,
        onPressed: () => _editor(context, ref),
        child: const Icon(Icons.add_rounded),
      ),
      appBar: AppBar(title: const Text('Categories')),
      body: cats.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('$e'),
        data: (list) => ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1, color: AppColors.divider),
          itemBuilder: (_, i) {
            final cat = list[i];
            return ListTile(
              title: Text(cat.name),
              subtitle: Text(cat.isActive ? 'Visible to listeners' : 'Hidden'),
              trailing: PopupMenuButton<String>(
                onSelected: (v) async {
                  final fs = ref.read(firestoreServiceProvider);
                  if (v == 'toggle') {
                    await fs.updateCategory(cat.id, {'isActive': !cat.isActive});
                  } else if (v == 'edit') {
                    await _editor(context, ref, category: cat);
                  }
                  ref.invalidate(adminCategoriesProvider);
                  ref.invalidate(categoriesProvider);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'toggle', child: Text('Toggle visibility')),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
