import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../models/report_model.dart';
import '../../models/song_model.dart';
import '../../providers/providers.dart';
import '../../widgets/admin_stat_card.dart';
import 'admin_app_settings_screen.dart';
import 'admin_categories_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_songs_screen.dart';
import 'admin_users_screen.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final gate = ref.read(isAdminProvider);
      if (!gate) {
        Navigator.of(context).maybePop();
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Elevated role required')),
        );
      }
    });
  }

  Future<void> _refreshStats() async {
    await ref.read(firestoreServiceProvider).recomputeStatsFromDb();
    ref.invalidate(adminStatsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Statistics refreshed')),
    );
  }

  Future<void> _pullRefresh() async {
    ref.invalidate(adminStatsProvider);
    ref.invalidate(activeSongsProvider);
    ref.invalidate(pendingReportsProvider);
    await Future<void>.delayed(const Duration(milliseconds: 400));
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(adminStatsProvider);
    final songs = ref.watch(activeSongsProvider);
    final reports = ref.watch(pendingReportsProvider);

    var latestSongs = <SongModel>[];
    songs.maybeWhen(
      data: (all) {
        latestSongs = [...all]
          ..sort((a, b) =>
              (b.createdAt ?? DateTime(1970))
                  .compareTo(a.createdAt ?? DateTime(1970)));
        latestSongs = latestSongs.take(6).toList();
      },
      orElse: () {},
    );

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _refreshStats,
        backgroundColor: AppColors.surfaceElevated,
        icon: const Icon(Icons.cached_rounded, color: AppColors.accent),
        label: const Text('Recount stats'),
      ),
      body: RefreshIndicator(
        onRefresh: _pullRefresh,
        edgeOffset: 120,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverAppBar(
              floating: false,
              pinned: true,
              title: Text('Curator cockpit'),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
              sliver: SliverToBoxAdapter(
                child: stats.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('$e'),
                  data: (s) => GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount:
                        MediaQuery.of(context).size.width > 600 ? 4 : 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.05,
                    children: [
                      AdminStatCard(
                        label: 'Listeners',
                        value: '${s?.totalUsers ?? 0}',
                        icon: Icons.groups_rounded,
                      ),
                      AdminStatCard(
                        label: 'Song catalogue',
                        value: '${s?.totalSongs ?? 0}',
                        icon: Icons.album_rounded,
                      ),
                      AdminStatCard(
                        label: 'Playlists saved',
                        value: '${s?.totalPlaylists ?? 0}',
                        icon: Icons.queue_music_rounded,
                      ),
                      AdminStatCard(
                        label: 'Open reports',
                        value: '${s?.totalReports ?? 0}',
                        icon: Icons.support_agent_rounded,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ..._navTiles(context),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 14),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Latest catalogue additions',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
            ),
            if (latestSongs.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text('No songs yet'),
                ),
              )
            else
              SliverList.separated(
                itemCount: latestSongs.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: AppColors.divider),
                itemBuilder: (_, i) {
                  final s = latestSongs[i];
                  return ListTile(
                    title: Text(s.title),
                    subtitle: Text(
                      '${s.artistName} • ${s.language} • ${s.isActive ? "live" : "hidden"}',
                    ),
                  );
                },
              ),
            reports.maybeWhen(
              data: (list) {
                if (list.isEmpty) {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }
                return SliverList(
                  delegate: SliverChildListDelegate([
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 32, 16, 8),
                      child: Text(
                        'Latest listener signals',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    ...list.take(4).map(
                          (ReportModel r) => ListTile(
                            title: Text(
                              r.reason,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text('Song ${r.songId} • ${r.status}'),
                            trailing:
                                const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const AdminReportsScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                  ]),
                );
              },
              orElse: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
    );
  }

  List<Widget> _navTiles(BuildContext context) {
    final entries = <_AdminEntry>[
      _AdminEntry(
        icon: Icons.music_note_rounded,
        label: 'Song catalogue editor',
        page: const AdminSongsScreen(),
      ),
      _AdminEntry(
        icon: Icons.graphic_eq_rounded,
        label: 'Category mood boards',
        page: const AdminCategoriesScreen(),
      ),
      _AdminEntry(
        icon: Icons.people_outline_rounded,
        label: 'Listener directory',
        page: const AdminUsersScreen(),
      ),
      _AdminEntry(
        icon: Icons.shield_rounded,
        label: 'Incident queue',
        page: const AdminReportsScreen(),
      ),
      _AdminEntry(
        icon: Icons.tune_rounded,
        label: 'Ambient configuration',
        page: const AdminAppSettingsScreen(),
      ),
    ];

    return entries
        .map(
          (e) => SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            sliver: SliverToBoxAdapter(
              child: Card(
                child: ListTile(
                  leading: Icon(e.icon),
                  title: Text(
                    e.label,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.accent,
                        ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => e.page),
                    );
                  },
                ),
              ),
            ),
          ),
        )
        .toList();
  }
}

class _AdminEntry {
  const _AdminEntry({
    required this.icon,
    required this.label,
    required this.page,
  });

  final IconData icon;
  final String label;
  final Widget page;
}
