import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/admin_dashboard_metrics.dart';
import 'package:temutim/models/admin_dashboard_overview.dart';
import 'package:temutim/models/competition.dart';
import 'package:temutim/models/student_profile.dart' show profileSkills;

void main() {
  final now = DateTime.utc(2026, 11, 18, 8);

  test('summarizes operational collaboration and pending invitations', () {
    final overview = AdminDashboardOverview.from(
      metrics: metrics(),
      competitions: const [],
      now: now,
    );

    expect(overview.pendingInvitations, 4);
    expect(overview.openPositions, 5);
    expect(overview.readyStudents, 7);
    expect(overview.hasMetrics, isTrue);
  });

  test('keeps unavailable metrics distinct from zero', () {
    final overview = AdminDashboardOverview.from(
      metrics: null,
      competitions: const [],
      now: now,
    );

    expect(overview.pendingInvitations, isNull);
    expect(overview.openPositions, isNull);
    expect(overview.readyStudents, isNull);
    expect(overview.hasMetrics, isFalse);
  });

  test('missing pending invitation key is a real zero', () {
    final overview = AdminDashboardOverview.from(
      metrics: metrics(invitations: const {'accepted': 3}),
      competitions: const [],
      now: now,
    );

    expect(overview.pendingInvitations, 0);
  });

  test('returns every catalog skill including zero counts in count order', () {
    final overview = AdminDashboardOverview.from(
      metrics: metrics(
        profileSkillCounts: const {
          'desain': 4,
          'analisis-data': 7,
          'penulisan': 4,
          'editing-video': 1,
        },
      ),
      competitions: const [],
      now: now,
    );

    expect(overview.profileSkillCounts, hasLength(profileSkills.length));
    expect(overview.profileSkillCounts.first.skillId, 'analisis-data');
    expect(overview.profileSkillCounts.first.count, 7);
    expect(
      overview.profileSkillCounts
          .singleWhere((item) => item.skillId == 'backend')
          .count,
      0,
    );
  });

  test('prioritizes invalid publication before upcoming deadline', () {
    final invalid = competition(
      id: 'invalid',
      title: '',
      deadline: now.add(const Duration(days: 20)),
      status: CompetitionStatus.draft,
    );
    final urgent = competition(
      id: 'urgent',
      deadline: now.add(const Duration(days: 2)),
      status: CompetitionStatus.published,
    );
    final later = competition(
      id: 'later',
      deadline: now.add(const Duration(days: 10)),
      status: CompetitionStatus.published,
    );

    final overview = AdminDashboardOverview.from(
      metrics: metrics(),
      competitions: [later, urgent, invalid],
      now: now,
    );

    expect(overview.priorityCompetitions.map((item) => item.competition.id), [
      'invalid',
      'urgent',
    ]);
    expect(
      overview.priorityCompetitions.first.kind,
      AdminCompetitionPriorityKind.publicationProblem,
    );
    expect(
      overview.priorityCompetitions.last.kind,
      AdminCompetitionPriorityKind.nearDeadline,
    );
  });

  test('expired competition is never labelled as an upcoming deadline', () {
    final overview = AdminDashboardOverview.from(
      metrics: metrics(),
      competitions: [
        competition(
          id: 'expired',
          deadline: now.subtract(const Duration(days: 1)),
          status: CompetitionStatus.published,
        ),
      ],
      now: now,
    );

    expect(overview.nearDeadlineCount, 0);
    expect(
      overview.priorityCompetitions.single.kind,
      AdminCompetitionPriorityKind.publicationProblem,
    );
  });
}

AdminDashboardMetrics metrics({
  Map<String, int> invitations = const {'pending': 4, 'accepted': 2},
  Map<String, int> demand = const {'analysis': 3},
  Map<String, int> ready = const {'analysis': 2},
  Map<String, int> profileSkillCounts = const {},
}) => AdminDashboardMetrics(
  updatedAt: DateTime.utc(2026, 11, 18),
  profiles: AdminProfileMetrics(
    total: 12,
    complete: 8,
    byProgram: const {},
    bySkill: profileSkillCounts,
    byInterest: const {},
  ),
  readiness: AdminReadinessMetrics(
    active: 7,
    byActivityType: const {},
    bySkill: ready,
  ),
  collaboration: AdminCollaborationMetrics(
    teamNeeds: 3,
    lecturerActivities: 2,
    lecturerRequestedPositions: 8,
    filledPositions: 3,
    uniqueStudents: 6,
    teamSkillDemand: demand,
  ),
  invitations: invitations,
  competitions: const AdminCompetitionMetrics(
    total: 4,
    byStatus: {'published': 3, 'draft': 1},
    byCategory: {'Business': 4},
  ),
);

Competition competition({
  required String id,
  String title = 'Business plan competition',
  required DateTime deadline,
  required CompetitionStatus status,
}) => Competition(
  id: id,
  title: title,
  organizer: 'UPI',
  category: 'Business',
  level: 'Nasional',
  description: 'Kompetisi business plan mahasiswa.',
  registrationUrl: 'https://example.com/register',
  registrationDeadline: deadline,
  status: status,
  creatorUid: 'admin',
  lastEditorUid: 'admin',
  revision: 1,
);
