import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../models/report_model.dart';
import '../../providers/providers.dart';

class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(adminReportsTimelineProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Incident queue')),
      body: reports.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('$e'),
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('Quiet shift — no incidents.'));
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, color: AppColors.divider),
            itemBuilder: (_, i) => _tile(context, ref, list[i]),
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, ReportModel r) {
    return ExpansionTile(
      title: Text('Song ${r.songId}'),
      subtitle: Text('Reporter ${r.userId}\n$r.reason'),
      childrenPadding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              FilledButton.tonal(
                onPressed: r.status != ReportStatus.reviewed
                    ? () async {
                        await ref
                            .read(firestoreServiceProvider)
                            .updateReportStatus(r.id, ReportStatus.reviewed);
                        ref.invalidate(adminReportsTimelineProvider);
                      }
                    : null,
                child: const Text('Mark reviewed'),
              ),
              const SizedBox(width: 10),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                ),
                onPressed: () async {
                  await ref
                      .read(firestoreServiceProvider)
                      .updateReportStatus(r.id, ReportStatus.removed);
                  await ref
                      .read(firestoreServiceProvider)
                      .deactivateSong(r.songId);
                  ref.invalidate(adminReportsTimelineProvider);
                  ref.invalidate(adminSongCatalogProvider);
                  ref.invalidate(activeSongsProvider);
                },
                child: const Text('Remove track'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
