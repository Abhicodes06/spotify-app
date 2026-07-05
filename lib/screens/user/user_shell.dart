import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/song_model.dart';
import '../../providers/providers.dart';
import '../../services/audio_player_service.dart';
import '../../widgets/custom_bottom_nav.dart';
import '../../widgets/mini_player.dart';
import 'full_player_screen.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';

class UserShell extends ConsumerStatefulWidget {
  const UserShell({super.key});

  @override
  ConsumerState<UserShell> createState() => _UserShellState();
}

class _UserShellState extends ConsumerState<UserShell> {
  Future<void> _openFullPlayer() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const FullPlayerScreen(),
      ),
    );
  }

  double _miniProgress(AudioPlayerController audio, SongModel song) {
    final totalMs = (audio.duration?.inMilliseconds ?? 0) > 0
        ? audio.duration!.inMilliseconds
        : song.durationMs;
    if (totalMs <= 0) return 0;
    return (audio.position.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(shellNavIndexProvider);
    final audio = ref.watch(audioControllerProvider);
    final miniSong = audio.currentSong;

    return Scaffold(
      body: IndexedStack(
        index: tab.clamp(0, 3),
        children: const [
          HomeScreen(),
          SearchScreen(),
          LibraryScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (miniSong != null)
              MiniPlayerBar(
                song: miniSong,
                playing: audio.playing,
                progress: _miniProgress(audio, miniSong),
                onTapExpand: _openFullPlayer,
                onTogglePlay: audio.togglePlay,
              ),
            CustomBottomNav(
              index: tab.clamp(0, 3),
              onChanged: (i) =>
                  ref.read(shellNavIndexProvider.notifier).state = i,
            ),
          ],
        ),
      ),
    );
  }
}
