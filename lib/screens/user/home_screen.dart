import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/providers.dart';
import '../../widgets/category_card.dart';
import '../../widgets/safe_network_image.dart';
import '../../widgets/section_header.dart';
import '../../widgets/song_card.dart';
import 'category_songs_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final songsAsync = ref.watch(activeSongsProvider);
    final catsAsync = ref.watch(categoriesProvider);
    final recentAsync = ref.watch(recentlyPlayedProvider);
    final settingsAsync = ref.watch(appSettingsProvider);
    final audio = ref.read(audioControllerProvider);

    final songs = songsAsync.value ?? [];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 120,
          top: 8,
          left: 0,
          right: 0,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: profile.when(
                    data: (u) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                        ),
                        Text(
                          u?.name ?? 'Listener',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.6,
                              ),
                        ),
                      ],
                    ),
                    loading: () =>
                        Text('Discover', style: Theme.of(context).textTheme.headlineSmall),
                    error: (_, __) =>
                        Text('Discover', style: Theme.of(context).textTheme.headlineSmall),
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      ref.read(shellNavIndexProvider.notifier).state = 1,
                  icon: const Icon(Icons.search_rounded),
                ),
              ],
            ),
          ),
          settingsAsync.maybeWhen(
            data: (s) {
              if ((s?.bannerImageUrl ?? '').trim().isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: AspectRatio(
                    aspectRatio: 16 / 6,
                    child: SafeNetworkImage(url: s!.bannerImageUrl),
                  ),
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () =>
                  ref.read(shellNavIndexProvider.notifier).state = 1,
              child: Ink(
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded,
                        color: AppColors.textSecondary),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Search songs, languages, moods',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          recentAsync.when(
            data: (list) {
              if (list.isEmpty) return const SizedBox.shrink();
              final slice = list.take(10).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: SectionHeader(title: 'Jump back in'),
                  ),
                  SizedBox(
                    height: 218,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemBuilder: (_, i) => SongCard(
                        song: slice[i],
                        showPremiumChip: true,
                        onTap: () => audio.playSingle(
                          slice[i],
                          contextQueue: slice,
                        ),
                      ),
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemCount: slice.length,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          songsAsync.when(
            data: (all) {
              if (all.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Curators have not activated any songs yet.'),
                );
              }

              final popular = [...all]..sort((a, b) => b.playCount.compareTo(a.playCount));
              final popularSlice = popular.take(12).toList();
              final premium = all.where((s) => s.isPremium).take(12).toList();

              return Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: SectionHeader(title: 'Popular right now'),
                  ),
                  SizedBox(
                    height: 218,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemBuilder: (_, i) => SongCard(
                        song: popularSlice[i],
                        showPremiumChip: true,
                        onTap: () => audio.playSingle(
                          popularSlice[i],
                          contextQueue: popularSlice,
                        ),
                      ),
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemCount: popularSlice.length,
                    ),
                  ),
                  if (premium.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
                      child: Row(
                        children: [
                          const Expanded(
                            child:
                                SectionHeader(title: 'Premium highlights'),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.premiumGlow,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'PLUS',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: AppColors.accent,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 218,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemBuilder: (_, i) => SongCard(
                          song: premium[i],
                          showPremiumChip: true,
                          onTap: () =>
                              audio.playSingle(premium[i], contextQueue: premium),
                        ),
                        separatorBuilder: (_, __) =>
                            const SizedBox(width: 12),
                        itemCount: premium.length,
                      ),
                    ),
                  ],
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Could not load music\n$e', textAlign: TextAlign.center),
            ),
          ),
          catsAsync.when(
            data: (cats) {
              if (cats.isEmpty) return const SizedBox.shrink();

              final fs = ref.read(firestoreServiceProvider);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: SectionHeader(title: 'Browse categories'),
                  ),
                  SizedBox(
                    height: 98,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemBuilder: (_, i) {
                        final cat = cats[i];
                        final matched =
                            fs.songsMatchingCategory(songs, cat);
                        return CategoryCard(
                          category: cat,
                          onTap: () async {
                            if (!context.mounted) return;
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => CategorySongsScreen(
                                  title: cat.name,
                                  subtitle:
                                      '${matched.length} curated tracks • ${matched.isEmpty ? "showing catalogue" : "language match"}',
                                  songs:
                                      matched.isEmpty ? songs : matched,
                                ),
                              ),
                            );
                          },
                        );
                      },
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: 12),
                      itemCount: cats.length,
                    ),
                  ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
