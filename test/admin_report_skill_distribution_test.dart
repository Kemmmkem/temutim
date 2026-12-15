import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/admin/admin_charts.dart';
import 'package:temutim/admin/admin_report_page.dart';
import 'package:temutim/admin/admin_ui.dart';
import 'package:temutim/models/admin_dashboard_metrics.dart';
import 'package:temutim/models/competition.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/competition_repository.dart';
import 'package:temutim/widgets/temutim_design_system.dart';

void main() {
  testWidgets('skill report highlights ties and expands active skills', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminReportPage(
            repository: _EmptyCompetitionRepository(),
            user: const AccountUser(
              uid: 'admin',
              email: 'admin@upi.edu',
              name: 'Admin',
              emailVerified: true,
              isLecturer: false,
              isAdmin: true,
            ),
            metricsSnapshot: AdminMetricsSnapshot(
              fromCache: false,
              metrics: _metrics(),
            ),
            metricsLoading: false,
            metricsError: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Informasi lomba'), findsNothing);
    expect(find.text('Kolaborasi kampus'), findsNothing);
    expect(
      find.byKey(const ValueKey('admin-report-section-picker')),
      findsOneWidget,
    );
    expect(find.text('Jenis laporan'), findsNothing);
    expect(find.text('Operasional kampus'), findsNothing);
    expect(find.text('Tambah dan perbarui'), findsNothing);
    expect(find.text('Pantau kebutuhan tim'), findsNothing);
    expect(find.byKey(const ValueKey('admin-report-operations')), findsNothing);
    expect(
      (tester.getCenter(find.text('Laporan kampus')).dy -
                  tester
                      .getCenter(
                        find.byKey(
                          const ValueKey('admin-report-section-picker'),
                        ),
                      )
                      .dy)
              .abs() <
          8,
      true,
    );
    expect(
      find.text('Pilih ranah untuk melihat rincian dan perbandingannya.'),
      findsNothing,
    );
    expect(
      find.textContaining('Data profil adalah snapshot terkini.'),
      findsNothing,
    );
    expect(
      find.textContaining('Jumlah dan persentase dihitung dari'),
      findsNothing,
    );
    expect(find.text('Ikhtisar mahasiswa'), findsNothing);
    expect(
      find.byKey(const ValueKey('admin-program-pie-chart')),
      findsOneWidget,
    );
    final programChart = tester.widget<AdminDonutChart>(
      find.byKey(const ValueKey('admin-program-pie-chart')),
    );
    expect(programChart.pie, true);
    expect(find.text('Kesiapan berdasarkan jenis kegiatan'), findsNothing);
    expect(find.text('Minat lomba mahasiswa'), findsOneWidget);
    expect(find.text('Profil lengkap � 3 dari 3'), findsNothing);

    expect(find.text('Paling diminati'), findsNWidgets(2));
    expect(find.text('AI/ML & Backend'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('admin-skill-highlight')),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint &&
              widget.painter is TemuTimWarmGradientArtwork,
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Lihat selengkapnya'), findsNWidgets(2));
    expect(
      find.byKey(const ValueKey('admin-distribution-Skill-ai-ml')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-distribution-Skill-backend')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-distribution-Skill-analisis-data')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('admin-distribution-Skill-desain')),
      findsNothing,
    );

    final topSkillBar = tester.widget<LinearProgressIndicator>(
      find.descendant(
        of: find.byKey(const ValueKey('admin-distribution-Skill-backend')),
        matching: find.byType(LinearProgressIndicator),
      ),
    );
    expect(topSkillBar.color, adminRed);
    final tiedTopSkillBar = tester.widget<LinearProgressIndicator>(
      find.descendant(
        of: find.byKey(const ValueKey('admin-distribution-Skill-ai-ml')),
        matching: find.byType(LinearProgressIndicator),
      ),
    );
    expect(tiedTopSkillBar.color, adminRed);
    final remainingSkillBar = tester.widget<LinearProgressIndicator>(
      find.descendant(
        of: find.byKey(
          const ValueKey('admin-distribution-Skill-analisis-bisnis'),
        ),
        matching: find.byType(LinearProgressIndicator),
      ),
    );
    expect(remainingSkillBar.color, const Color(0xFFD49A35));

    final skillExpandButton = find.byKey(
      const ValueKey('admin-skill-expand-button'),
    );
    await tester.ensureVisible(skillExpandButton);
    await tester.tap(skillExpandButton);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('admin-distribution-Skill-analisis-data')),
      findsOneWidget,
    );
    expect(find.text('Tampilkan ringkas'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('admin-distribution-Skill-desain')),
      findsOneWidget,
    );

    expect(
      find.byKey(const ValueKey('admin-interest-highlight')),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey('admin-distribution-Minat lomba-business-case'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-distribution-Minat lomba-hackathon')),
      findsNothing,
    );

    final interestExpandButton = find.byKey(
      const ValueKey('admin-interest-expand-button'),
    );
    await tester.ensureVisible(interestExpandButton);
    await tester.tap(interestExpandButton);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('admin-distribution-Minat lomba-hackathon')),
      findsOneWidget,
    );
  });
}

AdminDashboardMetrics _metrics() => AdminDashboardMetrics(
  updatedAt: DateTime.utc(2026, 11, 18),
  profiles: const AdminProfileMetrics(
    total: 6,
    complete: 6,
    byProgram: {'bisnis-digital': 3, 'pgsd': 2, 'kewirausahaan': 1},
    bySkill: {
      'ai-ml': 3,
      'backend': 3,
      'analisis-bisnis': 2,
      'basis-data': 2,
      'pengumpulan-data': 2,
      'pitching': 2,
      'analisis-data': 1,
    },
    byInterest: {'business-case': 2},
  ),
  readiness: const AdminReadinessMetrics(active: 0, byActivityType: {}),
  collaboration: const AdminCollaborationMetrics(
    teamNeeds: 0,
    lecturerActivities: 0,
    lecturerRequestedPositions: 0,
    filledPositions: 0,
    uniqueStudents: 0,
  ),
  invitations: const {},
  competitions: const AdminCompetitionMetrics(
    total: 0,
    byStatus: {},
    byCategory: {},
  ),
);

class _EmptyCompetitionRepository implements CompetitionRepository {
  @override
  Stream<List<Competition>> watchForAdmin() => Stream.value(const []);

  @override
  Stream<List<Competition>> watchPublished({DateTime? now}) =>
      Stream.value(const []);

  @override
  String newId() => 'new';

  @override
  Future<Competition> save(
    Competition value, {
    required int expectedRevision,
  }) async => value;

  @override
  Future<String> uploadPoster({
    required String competitionId,
    required String fileName,
    required Uint8List bytes,
  }) async => 'poster';

  @override
  Future<void> deletePoster(String path) async {}
}
