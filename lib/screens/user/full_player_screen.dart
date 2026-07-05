import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;

import '../../core/theme/app_colors.dart';
import '../../models/song_model.dart';
import '../../providers/providers.dart';
import '../../services/audio_player_service.dart';
import '../../widgets/safe_network_image.dart';

class FullPlayerScreen extends ConsumerStatefulWidget {
  const FullPlayerScreen({super.key});

  @override
  ConsumerState<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends ConsumerState<FullPlayerScreen> {
  bool _likedBusy = false;

  Future<void> _toggleLike(SongModel song) async {
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    final fs = ref.read(firestoreServiceProvider);
    setState(() => _likedBusy = true);
    try {
      final liked = await fs.isSongLiked(uid, song.id);
      if (liked) {
        await fs.unlikeSong(userId: uid, songId: song.id);
      } else {
        await fs.likeSong(userId: uid, songId: song.id);
      }
      ref.invalidate(likedIdsProvider);
    } finally {
      if (mounted) setState(() => _likedBusy = false);
    }
  }

  Future<void> _openPlaylistSheet(SongModel song) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Consumer(
        builder: (_, refSheet, _) {
          final playlistsAsync = refSheet.watch(playlistsProvider);
          return SafeArea(
            child: playlistsAsync.when(
              loading: () => const SizedBox(height: 180, child: Center(child: CircularProgressIndicator())),
              error: (e, _) =>
                  SizedBox(height: 180, child: Center(child: Text('$e'))),
              data: (playlists) {
                if (playlists.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(26),
                    child: Text(
                      'Create a playlist first from the Library tab.',
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(14),
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: playlists.length + 1,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AppColors.divider),
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return const ListTile(
                        title: Text('Add song to playlist'),
                        subtitle:
                            Text('Playlists inherit your curator permissions.'),
                      );
                    }
                    final pl = playlists[i - 1];
                    final uid = refSheet.watch(uidProvider);
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: SafeNetworkImage(url: pl.coverImageUrl),
                        ),
                      ),
                      title: Text(pl.name),
                      subtitle: Text('${pl.songIds.length} tracks'),
                      onTap: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        if (uid == null || uid != pl.userId) return;
                        await refSheet.read(firestoreServiceProvider).addSongToPlaylist(
                              playlistId: pl.id,
                              songId: song.id,
                            );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        messenger.showSnackBar(
                          SnackBar(content: Text('Added to "${pl.name}"')),
                        );
                      },
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _report(SongModel song) async {
    final uid = ref.read(uidProvider);
    if (uid == null) return;
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Report content'),
          content: TextField(
            controller: reasonCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Briefly explain the issue.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );
    if (ok != true || reasonCtrl.text.trim().length < 3) return;
    await ref.read(firestoreServiceProvider).submitReport(
          userId: uid,
          songId: song.id,
          reason: reasonCtrl.text.trim(),
        );
    reasonCtrl.dispose();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thank you — moderators notified.')),
      );
    }
  }

  double _progress(AudioPlayerController audio, SongModel song) {
    final totalMs = (audio.duration?.inMilliseconds ?? 0) > 0
        ? audio.duration!.inMilliseconds
        : song.durationMs;
    if (totalMs <= 0) return 0;
    return (audio.position.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final audio = ref.watch(audioControllerProvider);
    final song = audio.currentSong;
    final likedIds = ref.watch(likedIdsProvider).maybeWhen(
          data: (s) => s,
          orElse: () => <String>{},
        );

    if (song == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).maybePop();
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final liked = likedIds.contains(song.id);

    return Scaffold(
      appBar: AppBar(
        title: audio.queue.length > 1
            ? Text(
                '${audio.currentIndex + 1} • ${audio.queue.length}',
              )
            : const Text('Now playing'),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: AspectRatio(
                aspectRatio: 1,
                child: SafeNetworkImage(url: song.coverImageUrl),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              song.title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              song.artistName,
              style:
                  Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
              textAlign: TextAlign.center,
            ),
            if (song.isPremium)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(40),
                    color: AppColors.premiumGlow,
                  ),
                  child: const Text(
                    'PREMIUM TRACK',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.6,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            const Spacer(),
            Slider(
              value: _progress(audio, song),
              activeColor: AppColors.accent,
              onChanged: (v) {
                final totalMs =
                    (audio.duration?.inMilliseconds ?? 0) > 0
                        ? audio.duration!.inMilliseconds
                        : song.durationMs;
                if (totalMs <= 0) return;
                unawaited(
                  audio.seek(Duration(milliseconds: (v * totalMs).round())),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_fmt(audio.position)),
                  Text(
                    (audio.duration?.inMilliseconds ?? 0) > 0
                        ? _fmt(audio.duration!)
                        : song.durationLabel,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  iconSize: 36,
                  onPressed: audio.hasPreviousTrack
                      ? () => unawaited(audio.previous())
                      : null,
                  icon: const Icon(Icons.skip_previous_rounded),
                ),
                const SizedBox(width: 22),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    foregroundColor: Colors.black,
                    backgroundColor: AppColors.accent,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                  ),
                  icon: Icon(
                    audio.playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  onPressed:
                      audio.processingState == ProcessingState.loading ||
                              audio.processingState == ProcessingState.buffering
                          ? null
                          : () => unawaited(audio.togglePlay()),
                  label: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      audio.playing ? 'Pause' : 'Resume',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 22),
                IconButton(
                  iconSize: 36,
                  onPressed:
                      audio.hasNextTrack ? () => unawaited(audio.next()) : null,
                  icon: const Icon(Icons.skip_next_rounded),
                ),
              ],
            ),
            const SizedBox(height: 38),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  color: liked ? AppColors.accent : Colors.white70,
                  onPressed: _likedBusy ? null : () => _toggleLike(song),
                  icon: _likedBusy
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child:
                              CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          size: 30,
                        ),
                ),
                IconButton(
                  onPressed: () => _openPlaylistSheet(song),
                  icon: const Icon(Icons.playlist_add_rounded),
                  iconSize: 30,
                  color: Colors.white70,
                ),
                IconButton(
                  onPressed: () => _report(song),
                  iconSize: 30,
                  color: Colors.white70,
                  icon: const Icon(Icons.flag_circle_outlined),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _fmt(Duration d) {
    final ms = d.inMilliseconds;
    if (ms < 0) return '0:00';
    final totalSeconds = ms ~/ 1000;
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
