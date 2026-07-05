import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/providers.dart';
import '../../widgets/playlist_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/song_card.dart';
import 'playlist_detail_screen.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final likedIdsAsync = ref.watch(likedIdsProvider);
    final songsAsync = ref.watch(activeSongsProvider);
    final recentAsync = ref.watch(recentlyPlayedProvider);
    final playlistsAsync = ref.watch(playlistsProvider);
    final audio = ref.read(audioControllerProvider);
    final uid = ref.read(uidProvider);
    final fs = ref.read(firestoreServiceProvider);

    return ListView(
      padding: EdgeInsets.only(
        top: 12,
        left: 4,
        right: 4,
        bottom: MediaQuery.paddingOf(context).bottom + 132,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Your library',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: uid == null
                    ? null
                    : () async {
                        final ctrl = TextEditingController();
                        final name = await showDialog<String>(
                          context: context,
                          builder: (ctx) {
                            return AlertDialog(
                              title: const Text('Name your playlist'),
                              content: TextField(
                                controller: ctrl,
                                decoration: const InputDecoration(
                                  hintText: 'Chill afternoons',
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(ctx, ctrl.text.trim()),
                                  child: const Text('Create'),
                                ),
                              ],
                            );
                          },
                        );
                        ctrl.dispose();

                        if (name == null || name.isEmpty) return;
                        await fs.createPlaylist(userId: uid, name: name);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Created "$name"')),
                          );
                        }
                      },
                icon: const Icon(Icons.add_rounded),
                label: const Text('New playlist'),
              ),
            ],
          ),
        ),
        likedIdsAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('$e'),
          data: (ids) {
            final songs = songsAsync.value ?? [];
            final liked =
                songs.where((s) => ids.contains(s.id)).toList();
            if (liked.isEmpty && ids.isEmpty) {
              return const SizedBox(height: 4);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                const SectionHeader(title: 'Liked songs'),
                ...liked.take(400).map(
                      (song) => SongCard(
                        song: song,
                        dense: true,
                        onTap: () =>
                            audio.playSingle(song, contextQueue: liked),
                      ),
                    ),
              ],
            );
          },
        ),
        recentAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (list) {
            if (list.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 26),
                const SectionHeader(title: 'Recently played'),
                ...list.take(30).map(
                      (song) => SongCard(
                        song: song,
                        dense: true,
                        onTap: () => audio.playSingle(
                          song,
                          contextQueue: list,
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
        playlistsAsync.when(
          loading: () => const Center(child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          )),
          error: (e, _) => Text('$e'),
          data: (playlists) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 26),
                const SectionHeader(title: 'Your playlists'),
                if (playlists.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: Text(
                      'Playlist ideas live here.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: playlists.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisExtent: 220,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemBuilder: (_, i) {
                        final playlist = playlists[i];
                        return PlaylistCard(
                          playlist: playlist,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    PlaylistDetailScreen(playlistId: playlist.id),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
