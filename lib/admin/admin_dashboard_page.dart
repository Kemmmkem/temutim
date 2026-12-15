import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/admin_dashboard_metrics.dart';
import '../models/admin_dashboard_overview.dart';
import '../models/admin_report.dart';
import '../models/competition.dart';
import '../models/lecturer_role_catalog.dart' show lecturerSkills;
import '../models/student_profile.dart' show profileSkills;
import '../services/account_service.dart';
import '../services/competition_repository.dart';
import '../widgets/temutim_design_system.dart';
import '../widgets/authenticated_brand_header.dart';
import 'admin_competitions_page.dart';
import 'admin_ui.dart';

const _dashboardGold = Color(0xFFE3A62F);
const _dashboardGoldLight = Color(0xFFF6C85F);

const _skillBarGradients = <List<Color>>[
  [temutimGradientCrimson, temutimGradientCoral],
  [_dashboardGold, _dashboardGoldLight],
];

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({
    super.key,
    required this.repository,
    required this.user,
    required this.metricsSnapshot,
    required this.metricsLoading,
    required this.metricsError,
  });

  final CompetitionRepository repository;
  final AccountUser user;
  final AdminMetricsSnapshot? metricsSnapshot;
  final bool metricsLoading;
  final String? metricsError;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Competition>>(
    stream: repository.watchForAdmin(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting &&
          !snapshot.hasData) {
        return ListView(
          padding: authenticatedPageInsets,
          children: [
            const AuthenticatedBrandHeader(role: AuthenticatedHeaderRole.admin),
            const SizedBox(height: authenticatedHeaderContentGap),
            _dashboardHero(),
            const SizedBox(height: 10),
            _primaryAction(context, 0, 0),
            const SizedBox(height: 14),
            _campusMetrics(),
            const SizedBox(height: 18),
            const LinearProgressIndicator(minHeight: 2),
            const SizedBox(height: 10),
            Text(
              'Memuat informasi lomba…',
              style: adminText(12, 18, color: adminMuted),
            ),
          ],
        );
      }
      if (snapshot.hasError) {
        return AdminAsyncMessage(
          title: 'Dashboard belum dapat dimuat',
          description: _message(snapshot.error),
          icon: Icons.cloud_off_outlined,
        );
      }

      final items = snapshot.data ?? const <Competition>[];
      final report = AdminReport.fromCompetitions(items, now: DateTime.now());
      final overview = AdminDashboardOverview.from(
        metrics: metricsSnapshot?.metrics,
        competitions: items,
        now: DateTime.now(),
      );
      return RefreshIndicator(
        onRefresh: () async => repository.watchForAdmin().first,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: authenticatedPageInsets,
          children: [
            const AuthenticatedBrandHeader(role: AuthenticatedHeaderRole.admin),
            const SizedBox(height: authenticatedHeaderContentGap),
            _dashboardHero(),
            const SizedBox(height: 10),
            _primaryAction(context, report.total, report.nearDeadline),
            const SizedBox(height: 12),
            _campusMetrics(),
            if (overview.profileSkillCounts.isNotEmpty) ...[
              const SizedBox(height: 10),
              _skillPriorities(overview),
            ],
          ],
        ),
      );
    },
  );

  Widget _dashboardHero() => Container(
    key: const ValueKey('admin-dashboard-hero'),
    width: double.infinity,
    constraints: const BoxConstraints(minHeight: 140),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: adminRedGradient,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: TemuTimWarmGradientArtwork()),
          ),
        ),
        Positioned(
          right: -7,
          bottom: -8,
          width: 132,
          height: 132,
          child: IgnorePointer(
            child: Image.asset(
              'assets/temutim/robot-dashboard.png',
              key: const ValueKey('admin-dashboard-mascot'),
              fit: BoxFit.contain,
              semanticLabel: 'Maskot TemuTim menampilkan dashboard kampus',
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 112, 22),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Dashboard kampus',
                  key: const ValueKey('admin-dashboard-title'),
                  maxLines: 1,
                  style: adminText(
                    24,
                    30,
                    color: Colors.white,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Pantau kebutuhan kampus dan lanjutkan pekerjaan penting.',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: adminText(12, 18, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _campusMetrics() {
    final snapshot = metricsSnapshot;
    final metrics = snapshot?.metrics;
    final competitions = metrics?.competitions;
    final activeCount = competitions?.published;
    final studentCount = metrics?.profiles.total;
    final collaborationCount = metrics?.collaboration.teamNeeds;
    final lecturerCount = metrics?.lecturers.available == true
        ? metrics!.lecturers.total
        : null;

    return Container(
      key: const ValueKey('admin-campus-summary'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: adminCardDecoration(),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ringkasan kampus',
                      style: adminText(
                        15,
                        20,
                        color: adminInk,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: adminPink,
                      border: Border.all(
                        color: adminRed.withValues(alpha: 0.14),
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: adminRed,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          metricsError != null
                              ? 'Offline'
                              : snapshot?.fromCache == true
                              ? 'Tersimpan'
                              : 'Realtime',
                          style: adminText(9, 12, color: adminRed),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 1),
              Text(
                metrics == null
                    ? metricsError != null
                          ? 'Data belum dapat diperbarui.'
                          : 'Memuat data kampus…'
                    : 'Diperbarui ${_updatedLabel(metrics.updatedAt)}',
                style: adminText(9, 13, color: adminMuted),
              ),
              const SizedBox(height: 10),
              _userComposition(studentCount, lecturerCount),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _kpi(
                      activeCount?.toString() ?? '—',
                      'Lomba aktif',
                      Icons.emoji_events_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _kpi(
                      collaborationCount?.toString() ?? '—',
                      'Kebutuhan tim',
                      Icons.hub_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _userComposition(int? students, int? lecturers) {
    final available = students != null && lecturers != null;
    final total = (students ?? 0) + (lecturers ?? 0);
    return Container(
      key: const ValueKey('admin-user-composition'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: adminCardDecoration(compact: true),
      child: available
          ? Row(
              children: [
                Semantics(
                  label:
                      '$students mahasiswa dan $lecturers dosen, total $total pengguna',
                  child: SizedBox.square(
                    dimension: 82,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          key: const ValueKey('admin-user-composition-chart'),
                          size: const Size.square(82),
                          painter: _UserCompositionPainter(
                            students: students,
                            lecturers: lecturers,
                          ),
                        ),
                        Text(
                          '$total',
                          style: adminText(
                            20,
                            24,
                            color: adminInk,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Komposisi pengguna',
                        style: adminText(13, 18, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$total total pengguna',
                        style: adminText(10, 15, color: adminMuted),
                      ),
                      const SizedBox(height: 8),
                      _compositionLegend(
                        color: temutimGradientCrimson,
                        text: '$students Mahasiswa',
                      ),
                      const SizedBox(height: 5),
                      _compositionLegend(
                        color: _dashboardGold,
                        text: '$lecturers Dosen',
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Row(
              children: [
                const Icon(
                  Icons.donut_large_rounded,
                  color: adminMuted,
                  size: 30,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Komposisi pengguna',
                        style: adminText(13, 18, weight: FontWeight.w700),
                      ),
                      Text(
                        'Data mahasiswa dan dosen belum tersedia.',
                        style: adminText(10, 15, color: adminMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _compositionLegend({required Color color, required String text}) =>
      Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(text, style: adminText(10, 14, weight: FontWeight.w600)),
        ],
      );

  Widget _kpi(String value, String label, IconData icon) => Container(
    key: ValueKey('admin-kpi-$label'),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
    decoration: adminCardDecoration(compact: true),
    child: Stack(
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: adminPink,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: adminRed, size: 18),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    style: adminText(
                      17,
                      20,
                      color: adminInk,
                      weight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: adminText(9, 12, color: adminMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _primaryAction(
    BuildContext context,
    int totalCompetitions,
    int nearDeadline,
  ) => Container(
    key: const ValueKey('admin-competition-hero'),
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
    decoration: adminCardDecoration(large: true),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'INFORMASI LOMBA',
          style: adminText(10, 14, color: adminRed, weight: FontWeight.w600),
        ),
        const SizedBox(height: 5),
        Text(
          totalCompetitions == 0
              ? 'Tambahkan peluang lomba'
              : 'Kelola peluang lomba kampus',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: adminText(18, 23, color: adminInk, weight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          totalCompetitions == 0
              ? 'Belum ada informasi lomba di TemuTim.'
              : nearDeadline == 0
              ? '$totalCompetitions informasi lomba tersedia.'
              : '$nearDeadline lomba mendekati tenggat.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: adminText(12, 18, color: adminMuted),
        ),
        const SizedBox(height: 9),
        FilledButton.icon(
          onPressed: () => _openCompetitions(context, create: true),
          style: FilledButton.styleFrom(
            backgroundColor: adminRed,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          icon: const Icon(Icons.add_rounded, size: 17),
          label: const Text('Tambah lomba'),
        ),
      ],
    ),
  );

  Widget _skillPriorities(AdminDashboardOverview overview) => Container(
    key: const ValueKey('admin-skill-priorities'),
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: adminCardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Skill mahasiswa tersedia',
          style: adminText(13, 18, weight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        Text(
          'Berdasarkan skill yang dicantumkan mahasiswa di profil.',
          style: adminText(9, 13, color: adminMuted),
        ),
        const SizedBox(height: 12),
        _skillBarChart(overview),
      ],
    ),
  );

  Widget _skillBarChart(AdminDashboardOverview overview) {
    final maxCount = overview.profileSkillCounts.fold<int>(
      1,
      (current, item) => item.count > current ? item.count : current,
    );

    return Column(
      children: [
        for (final (index, item)
            in overview.profileSkillCounts.take(5).indexed) ...[
          if (index > 0) const SizedBox(height: 10),
          _skillBar(
            skillId: item.skillId,
            label:
                profileSkills[item.skillId] ??
                lecturerSkills[item.skillId] ??
                item.skillId,
            count: item.count,
            maxCount: maxCount,
            colorIndex: index,
          ),
        ],
      ],
    );
  }

  Widget _skillBar({
    required String skillId,
    required String label,
    required int count,
    required int maxCount,
    required int colorIndex,
  }) {
    final safeCount = count.clamp(0, maxCount);
    final countFactor = safeCount == 0 ? 0.04 : safeCount / maxCount;
    final barColors = _skillBarGradients[colorIndex == 0 ? 0 : 1];

    return Semantics(
      label: '$label, $count mahasiswa',
      child: Row(
        key: ValueKey('admin-skill-bar-row-$skillId'),
        children: [
          SizedBox(
            width: 78,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: adminText(9, 12, weight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 22,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: countFactor,
                  child: Container(
                    key: ValueKey('admin-skill-bar-$skillId'),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: barColors),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 72,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                '$count mahasiswa',
                style: adminText(
                  10,
                  14,
                  color: adminRed,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCompetitions(BuildContext context, {bool create = false}) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AdminCompetitionsPage(
            repository: repository,
            user: user,
            createOnOpen: create,
          ),
        ),
      );

  String _updatedLabel(DateTime value) {
    final local = value.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}

class _UserCompositionPainter extends CustomPainter {
  const _UserCompositionPainter({
    required this.students,
    required this.lecturers,
  });

  final int students;
  final int lecturers;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) - 10) / 2;
    const strokeWidth = 11.0;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..color = const Color(0xFFF2E4E8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, track);

    final total = students + lecturers;
    if (total <= 0) return;

    const start = -math.pi / 2;
    const gap = 0.035;
    final studentSweep = (math.pi * 2 * students / total).clamp(
      0.0,
      math.pi * 2,
    );
    final lecturerSweep = math.pi * 2 - studentSweep;
    final studentPaint = Paint()
      ..color = temutimGradientCrimson
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    final lecturerPaint = Paint()
      ..color = _dashboardGold
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    if (students > 0) {
      canvas.drawArc(
        bounds,
        start,
        math.max(0, studentSweep - gap),
        false,
        studentPaint,
      );
    }
    if (lecturers > 0) {
      canvas.drawArc(
        bounds,
        start + studentSweep,
        math.max(0, lecturerSweep - gap),
        false,
        lecturerPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _UserCompositionPainter oldDelegate) =>
      oldDelegate.students != students || oldDelegate.lecturers != lecturers;
}

String _message(Object? error) => error is CompetitionProblem
    ? error.message
    : 'Periksa koneksi dan izin akun, lalu coba lagi.';
