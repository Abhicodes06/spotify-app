import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../models/song_model.dart';
import '../../providers/providers.dart';
import '../../widgets/song_card.dart';

class CategorySongsScreen extends ConsumerWidget {
  const CategorySongsScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.songs,
  });

  final String title;
  final String subtitle;
  final List<SongModel> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.read(audioControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: songs.isEmpty
          ? Center(
              child: Text(
                'No songs for this grouping yet.',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            )
          : ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + 24,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                  child: Text(
                    subtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
                ...songs.map(
                  (song) => SongCard(
                    song: song,
                    dense: true,
                    showPremiumChip: true,
                    onTap: () =>
                        audio.playSingle(song, contextQueue: songs),
                  ),
                ),
              ],
            ),
    );
  }
}
