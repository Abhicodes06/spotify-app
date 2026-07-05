import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/playlist_model.dart';
import '../../models/song_model.dart';
import '../../providers/providers.dart';
import '../../widgets/safe_network_image.dart';
import '../../widgets/song_card.dart';
import '../../core/theme/app_colors.dart';

final _playlistSongProvider =
    StreamProvider.family<PlaylistDetailState, String>((ref, playlistId) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.playlistStream(playlistId).asyncMap((pl) async {
    if (pl == null) {
      return const PlaylistDetailState(playlist: null, songs: []);
    }
    final songs = await fs.fetchSongsByIds(pl.songIds);
    return PlaylistDetailState(playlist: pl, songs: songs);
  });
});

class PlaylistDetailState {
  const PlaylistDetailState({required this.playlist, required this.songs});

  final PlaylistModel? playlist;
  final List<SongModel> songs;
}

class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_playlistSongProvider(playlistId));
    final fs = ref.read(firestoreServiceProvider);
    final uid = ref.read(uidProvider);
    final audio = ref.read(audioControllerProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          data.when(
            data: (state) => SliverAppBar(
              expandedHeight: 240,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  state.playlist?.name ?? 'Playlist',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    SafeNetworkImage(
                      url: state.playlist?.coverImageUrl ?? '',
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: .2),
                            Colors.black.withValues(alpha: .92),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            loading: () => const SliverAppBar(
              title: Text('Playlist'),
            ),
            error: (e, _) =>
                const SliverAppBar(title: Text('Playlist unavailable')),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  data.maybeWhen(
                    data: (state) =>
                        Text('${state.songs.length} songs • ${state.playlist?.songIds.length ?? 0} queued IDs'),
                    orElse: () => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: data.maybeWhen(
                      data: (state) =>
                          state.songs.isEmpty
                              ? null
                              : () => audio.playQueue(
                                    songs: state.songs,
                                    initialIndex: 0,
                                  ),
                      orElse: () => null,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text(
                      'Play everything',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const Divider(height: 40, color: AppColors.divider),
                ],
              ),
            ),
          ),
          data.maybeWhen(
            data: (state) => SliverList.separated(
              itemCount: state.songs.length,
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                color: AppColors.divider,
              ),
              itemBuilder: (_, i) {
                final song = state.songs[i];
                return Dismissible(
                  direction: uid == state.playlist?.userId &&
                          uid != null
                      ? DismissDirection.endToStart
                      : DismissDirection.none,
                  key: ValueKey(song.id),
                  background: Container(
                    color: Colors.redAccent.withValues(alpha: .25),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    child: const Icon(Icons.delete_outline_rounded),
                  ),
                  onDismissed: (_) async {
                    if (state.playlist == null || uid != state.playlist!.userId) {
                      return;
                    }
                    await fs.removeSongFromPlaylist(
                      playlistId: state.playlist!.id,
                      songId: song.id,
                    );
                  },
                  child: SongCard(
                    song: song,
                    dense: true,
                    showPremiumChip: false,
                    onTap: () => audio.playSingle(
                      song,
                      contextQueue: state.songs,
                    ),
                  ),
                );
              },
            ),
            orElse: () => const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 140)),
        ],
      ),
    );
  }
}
