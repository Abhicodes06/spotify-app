import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../models/song_model.dart';
import '../../providers/providers.dart';
import '../../widgets/song_card.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final songsAsync = ref.watch(activeSongsProvider);
    final audio = ref.read(audioControllerProvider);
    final q = _controller.text;

    final results = songsAsync.maybeWhen(
      data: (all) => ref.read(firestoreServiceProvider).searchLocal(all, q),
      orElse: () => const <SongModel>[],
    );

    final List<SongModel> pool = songsAsync.maybeWhen(
      data: (all) => all,
      orElse: () => const <SongModel>[],
    );

    return Column(
      children: [
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: TextField(
            controller: _controller,
            autofocus: false,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search titles, artists, languages',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: songsAsync.when(
            data: (_) {
              if (q.trim().length < 2) {
                return Center(
                  child: Text(
                    'Type at least two characters.',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                );
              }
              if (results.isEmpty) {
                return const Center(child: Text('No matches yet'));
              }
              return ListView.separated(
                padding:
                    EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 120),
                itemBuilder: (_, i) {
                  final song = results[i];
                  return SongCard(
                    song: song,
                    dense: true,
                    showPremiumChip: true,
                    onTap: () => audio.playSingle(
                      song,
                      contextQueue: results.length > 5 ? results : pool,
                    ),
                  );
                },
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: AppColors.divider),
                itemCount: results.length,
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error loading catalogue\n$e')),
          ),
        ),
      ],
    );
  }
}
