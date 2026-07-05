import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/safety.dart';
import '../../models/song_model.dart';
import '../../providers/providers.dart';

class AdminSongsScreen extends ConsumerWidget {
  const AdminSongsScreen({super.key});

  Future<void> _openSongSheet(
    BuildContext context,
    WidgetRef ref, {
    SongModel? song,
  }) async {
    final title = TextEditingController(text: song?.title ?? '');
    final artist = TextEditingController(text: song?.artistName ?? '');
    final audioUrl = TextEditingController(text: song?.audioUrl ?? '');
    final coverUrl = TextEditingController(text: song?.coverImageUrl ?? '');
    final duration = TextEditingController(
      text: song?.durationSeconds.toString() ?? '180',
    );
    final language = TextEditingController(text: song?.language ?? 'English');
    final uploadedBy = TextEditingController(
      text: song?.uploadedBy ?? ref.read(uidProvider) ?? 'admin',
    );
    bool active = song?.isActive ?? true;
    bool premium = song?.isPremium ?? false;

    if (!context.mounted) return;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx2, setS) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
              top: 12,
              left: 22,
              right: 22,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        song == null ? 'Add song' : 'Edit song',
                        style:
                            Theme.of(ctx2).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
                  TextField(controller: artist, decoration: const InputDecoration(labelText: 'Artist')),
                  TextField(controller: audioUrl, decoration: const InputDecoration(labelText: 'audioUrl')),
                  TextField(controller: coverUrl, decoration: const InputDecoration(labelText: 'coverImageUrl')),
                  TextField(controller: duration, decoration: const InputDecoration(labelText: 'duration seconds'), keyboardType: TextInputType.number),
                  TextField(controller: language, decoration: const InputDecoration(labelText: 'language')),
                  TextField(controller: uploadedBy, decoration: const InputDecoration(labelText: 'uploadedBy uid/email')),
                  SwitchListTile(
                    value: active,
                    activeThumbColor: AppColors.accent,
                    title: const Text('Catalogue visible'),
                    onChanged: (v) => setS(() => active = v),
                  ),
                  SwitchListTile(
                    value: premium,
                    activeThumbColor: AppColors.accent,
                    title: const Text('Premium track'),
                    onChanged: (v) => setS(() => premium = v),
                  ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(ctx, true),
                    icon: const Icon(Icons.save_rounded),
                    label: Text(song == null ? 'Publish' : 'Update'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    try {
      if (ok == true && context.mounted) {
        final fs = ref.read(firestoreServiceProvider);
        final seconds = parseIntFlexible(duration.text, 180);
        if (song == null) {
          await fs.createSong({
            'title': title.text.trim(),
            'artistName': artist.text.trim(),
            'audioUrl': audioUrl.text.trim(),
            'coverImageUrl': coverUrl.text.trim(),
            'duration': seconds,
            'language': language.text.trim(),
            'isActive': active,
            'isPremium': premium,
            'playCount': 0,
            'uploadedBy': uploadedBy.text.trim(),
          });
        } else {
          await fs.updateSong(song.id, {
            'title': title.text.trim(),
            'artistName': artist.text.trim(),
            'audioUrl': audioUrl.text.trim(),
            'coverImageUrl': coverUrl.text.trim(),
            'duration': seconds,
            'language': language.text.trim(),
            'isActive': active,
            'isPremium': premium,
            'uploadedBy': uploadedBy.text.trim(),
          });
        }
        ref.invalidate(adminSongCatalogProvider);
        ref.invalidate(activeSongsProvider);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(song == null ? 'Song drafted' : 'Song refreshed')),
          );
        }
      }
    } finally {
      title.dispose();
      artist.dispose();
      audioUrl.dispose();
      coverUrl.dispose();
      duration.dispose();
      language.dispose();
      uploadedBy.dispose();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(adminSongCatalogProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.black,
        onPressed: () => _openSongSheet(context, ref),
        child: const Icon(Icons.add_rounded),
      ),
      appBar: AppBar(
        title: const Text('Song catalogue'),
      ),
      body: songs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('$e'),
        data: (list) {
          if (list.isEmpty) return const Center(child: Text('No songs yet'));

          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, color: AppColors.divider),
            itemBuilder: (_, i) {
              final song = list[i];
              return ListTile(
                title: Text(song.title),
                subtitle: Text(
                  '${song.artistName} • ${song.durationSeconds}s • ${song.language} '
                  '${song.isPremium ? "(premium)" : ""}',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) async {
                    final fs = ref.read(firestoreServiceProvider);
                    if (value == 'toggle') {
                      await fs.updateSong(song.id, {'isActive': !song.isActive});
                    } else if (value == 'delete') {
                      await fs.updateSong(song.id, {'isActive': false});
                    } else if (value == 'edit') {
                      await _openSongSheet(context, ref, song: song);
                    }
                    ref.invalidate(adminSongCatalogProvider);
                    ref.invalidate(activeSongsProvider);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(value: 'toggle', child: Text('Toggle catalogue')),
                    const PopupMenuItem(value: 'delete', child: Text('Deactivate')),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
