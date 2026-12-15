import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/admin/admin_excel_export.dart';
import 'package:temutim/models/admin_dashboard_metrics.dart';
import 'package:temutim/models/admin_report.dart';
import 'package:temutim/models/competition.dart';

void main() {
  test('managerial workbook contains native charts and five worksheets', () {
    final bytes = buildAdminReportWorkbook(
      generatedAt: DateTime(2026, 11, 25, 16, 30),
      metrics: _metrics(),
      competitionReport: const AdminReport(
        total: 3,
        byStatus: {
          CompetitionStatus.draft: 1,
          CompetitionStatus.scheduled: 0,
          CompetitionStatus.published: 2,
        },
        byCategory: {'Business case': 2, 'UI/UX': 1},
        nearDeadline: 1,
      ),
    );

    expect(bytes.take(2), [0x50, 0x4B]);
    final archive = ZipDecoder().decodeBytes(bytes);
    final names = archive.files.map((file) => file.name).toList();
    expect(
      names.where((name) => name.startsWith('xl/worksheets/sheet')),
      hasLength(5),
    );
    expect(names.any((name) => name.startsWith('xl/charts/chart')), isTrue);
    expect(names.any((name) => name.startsWith('xl/drawings/drawing')), isTrue);
  });
}

AdminDashboardMetrics _metrics() => AdminDashboardMetrics(
  updatedAt: DateTime(2026, 11, 25, 16, 25),
  profiles: const AdminProfileMetrics(
    total: 24,
    complete: 18,
    byProgram: {'Bisnis Digital': 14, 'PGSD': 6, 'Kewirausahaan': 4},
    bySkill: {'AI/ML': 9, 'Backend': 7, 'Desain': 5},
    byInterest: {'Business case': 12, 'UI/UX': 8, 'Hackathon': 4},
  ),
  readiness: const AdminReadinessMetrics(
    active: 15,
    byActivityType: {'Lomba': 10, 'Proyek': 5},
  ),
  collaboration: const AdminCollaborationMetrics(
    teamNeeds: 7,
    lecturerActivities: 3,
    lecturerRequestedPositions: 8,
    filledPositions: 5,
    uniqueStudents: 12,
    teamSkillDemand: {'Backend': 6, 'Frontend': 4, 'UI/UX': 3},
  ),
  lecturers: const AdminLecturerMetrics(
    total: 5,
    activityCount: 8,
    activitiesByType: {'Penelitian': 5, 'Pengabdian': 3},
    activeCount: 4,
    activitiesByMonth: {'2026-09': 2, '2026-10': 3, '2026-11': 3},
    uniqueStudents: 12,
    requestedPositions: 8,
    filledPositions: 5,
  ),
  invitations: const {},
  competitions: const AdminCompetitionMetrics(
    total: 3,
    byStatus: {'published': 2, 'draft': 1},
    byCategory: {'Business case': 2, 'UI/UX': 1},
  ),
);
