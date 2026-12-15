import 'admin_dashboard_metrics.dart';
import 'competition.dart';
import 'student_profile.dart' as student_catalog;

enum AdminCompetitionPriorityKind { publicationProblem, nearDeadline }

class AdminCompetitionPriority {
  const AdminCompetitionPriority({
    required this.competition,
    required this.kind,
  });

  final Competition competition;
  final AdminCompetitionPriorityKind kind;
}

class AdminProfileSkill {
  const AdminProfileSkill({required this.skillId, required this.count});

  final String skillId;
  final int count;
}

class AdminDashboardOverview {
  const AdminDashboardOverview({
    required this.hasMetrics,
    required this.pendingInvitations,
    required this.openPositions,
    required this.readyStudents,
    required this.profileSkillCounts,
    required this.priorityCompetitions,
    required this.nearDeadlineCount,
  });

  final bool hasMetrics;
  final int? pendingInvitations;
  final int? openPositions;
  final int? readyStudents;
  final List<AdminProfileSkill> profileSkillCounts;
  final List<AdminCompetitionPriority> priorityCompetitions;
  final int nearDeadlineCount;

  int get attentionCount =>
      priorityCompetitions.length + (pendingInvitations ?? 0);

  factory AdminDashboardOverview.from({
    required AdminDashboardMetrics? metrics,
    required List<Competition> competitions,
    required DateTime now,
  }) {
    final priorities = <AdminCompetitionPriority>[];
    var nearDeadlines = 0;

    for (final competition in competitions) {
      final errors = competition.publicationErrors(now);
      if (errors.isNotEmpty) {
        priorities.add(
          AdminCompetitionPriority(
            competition: competition,
            kind: AdminCompetitionPriorityKind.publicationProblem,
          ),
        );
        continue;
      }

      final remaining = competition.registrationDeadline.difference(now);
      final isNearDeadline =
          competition.status == CompetitionStatus.published &&
          !remaining.isNegative &&
          remaining <= const Duration(days: 7);
      if (isNearDeadline) {
        nearDeadlines++;
        priorities.add(
          AdminCompetitionPriority(
            competition: competition,
            kind: AdminCompetitionPriorityKind.nearDeadline,
          ),
        );
      }
    }

    priorities.sort((left, right) {
      final kind = left.kind.index.compareTo(right.kind.index);
      if (kind != 0) return kind;
      return left.competition.registrationDeadline.compareTo(
        right.competition.registrationDeadline,
      );
    });

    final profileSkillCounts = <AdminProfileSkill>[];
    if (metrics != null) {
      final skillIds = {
        ...student_catalog.profileSkills.keys,
        ...metrics.profiles.bySkill.keys,
      };
      for (final skillId in skillIds) {
        profileSkillCounts.add(
          AdminProfileSkill(
            skillId: skillId,
            count: metrics.profiles.bySkill[skillId] ?? 0,
          ),
        );
      }
      profileSkillCounts.sort((left, right) {
        final count = right.count.compareTo(left.count);
        if (count != 0) return count;
        final leftLabel =
            student_catalog.profileSkills[left.skillId] ?? left.skillId;
        final rightLabel =
            student_catalog.profileSkills[right.skillId] ?? right.skillId;
        return leftLabel.compareTo(rightLabel);
      });
    }

    return AdminDashboardOverview(
      hasMetrics: metrics != null,
      pendingInvitations:
          metrics?.invitations['pending'] ?? (metrics == null ? null : 0),
      openPositions: metrics?.collaboration.openPositions,
      readyStudents: metrics?.readiness.active,
      profileSkillCounts: List.unmodifiable(profileSkillCounts),
      priorityCompetitions: List.unmodifiable(priorities),
      nearDeadlineCount: nearDeadlines,
    );
  }
}
