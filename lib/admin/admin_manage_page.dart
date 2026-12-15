import 'package:flutter/material.dart';

import '../models/admin_dashboard_metrics.dart';
import '../services/account_service.dart';
import '../services/competition_repository.dart';
import 'admin_collaboration_page.dart';
import 'admin_competitions_page.dart';
import 'admin_ui.dart';

class AdminManagePage extends StatelessWidget {
  const AdminManagePage({
    super.key,
    required this.repository,
    required this.user,
    required this.metricsSnapshot,
    required this.metricsError,
  });

  final CompetitionRepository repository;
  final AccountUser user;
  final AdminMetricsSnapshot? metricsSnapshot;
  final String? metricsError;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const AdminPageHeader(
        title: 'Kelola',
        subtitle: 'Pilih informasi kampus yang ingin kamu perbarui.',
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Text(
              'Operasional kampus',
              style: adminText(17, 24, weight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            _destination(
              context,
              icon: Icons.emoji_events_outlined,
              title: 'Informasi lomba',
              description: 'Tambah dan perbarui peluang lomba kampus.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      AdminCompetitionsPage(repository: repository, user: user),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _destination(
              context,
              icon: Icons.groups_outlined,
              title: 'Kolaborasi kampus',
              description: 'Pantau kebutuhan tim dan kegiatan dosen.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AdminCollaborationPage(
                    metricsSnapshot: metricsSnapshot,
                    metricsError: metricsError,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _destination(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) => Material(
    color: Colors.white,
    elevation: 1,
    shadowColor: adminCardShadowColor,
    shape: adminCardShape(),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: adminPink,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: adminRed),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: adminText(14, 20, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: adminText(11, 17, color: adminMuted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: adminMuted),
          ],
        ),
      ),
    ),
  );
}
