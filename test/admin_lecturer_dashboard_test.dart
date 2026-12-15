import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/admin/admin_charts.dart';
import 'package:temutim/admin/admin_report_page.dart';
import 'package:temutim/models/admin_dashboard_metrics.dart';
import 'package:temutim/models/competition.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/competition_repository.dart';

void main() {
  testWidgets('lecturer report shows four campus decision indicators', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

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

    await tester.tap(find.byKey(const ValueKey('admin-report-section-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('admin-report-option-dosen')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('admin-lecturer-participation')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-lecturer-activity-trend')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('admin-lecturer-activity-trend')),
        matching: find.byType(AdminLineChart),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-lecturer-activity-types')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-lecturer-student-involvement')),
      findsOneWidget,
    );
    expect(find.text('3 dari 5 dosen aktif'), findsOneWidget);
    expect(find.text('8 mahasiswa unik'), findsOneWidget);
    expect(find.text('9 terisi · 12 posisi'), findsOneWidget);
    expect(find.textContaining('bidang dosen belum'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

AdminDashboardMetrics _metrics() => AdminDashboardMetrics(
  updatedAt: DateTime.utc(2026, 11, 19),
  profiles: const AdminProfileMetrics(
    total: 0,
    complete: 0,
    byProgram: {},
    bySkill: {},
    byInterest: {},
  ),
  readiness: const AdminReadinessMetrics(active: 0, byActivityType: {}),
  collaboration: const AdminCollaborationMetrics(
    teamNeeds: 0,
    lecturerActivities: 4,
    lecturerRequestedPositions: 12,
    filledPositions: 9,
    uniqueStudents: 8,
  ),
  lecturers: const AdminLecturerMetrics(
    total: 5,
    activeCount: 3,
    activityCount: 4,
    activitiesByType: {'scientific': 3, 'community': 1},
    activitiesByMonth: {'2026-09': 1, '2026-10': 1, '2026-11': 2},
    uniqueStudents: 8,
    requestedPositions: 12,
    filledPositions: 9,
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
