class AdminDashboardMetrics {
  const AdminDashboardMetrics({
    required this.updatedAt,
    required this.profiles,
    required this.readiness,
    required this.collaboration,
    required this.invitations,
    required this.competitions,
    this.lecturers = const AdminLecturerMetrics.unavailable(),
  });

  final DateTime updatedAt;
  final AdminProfileMetrics profiles;
  final AdminReadinessMetrics readiness;
  final AdminCollaborationMetrics collaboration;
  final AdminLecturerMetrics lecturers;
  final Map<String, int> invitations;
  final AdminCompetitionMetrics competitions;

  int get completionPercent => profiles.total == 0
      ? 0
      : ((profiles.complete / profiles.total) * 100).round();

  factory AdminDashboardMetrics.fromDatabase(Map<String, dynamic> data) {
    if (![1, 2].contains(data['schema_version']) ||
        data['updated_at'] is! String) {
      throw const FormatException('Ringkasan kampus belum lengkap.');
    }
    final updatedAt = DateTime.tryParse(data['updated_at'] as String);
    if (updatedAt == null) {
      throw const FormatException('Waktu pembaruan ringkasan tidak valid.');
    }
    final metrics = _map(data['metrics'], 'metrics');
    final lecturerData = metrics['lecturers'];
    return AdminDashboardMetrics(
      updatedAt: updatedAt,
      profiles: AdminProfileMetrics.fromMap(
        _map(metrics['profiles'], 'profiles'),
      ),
      readiness: AdminReadinessMetrics.fromMap(
        _map(metrics['readiness'], 'readiness'),
      ),
      collaboration: AdminCollaborationMetrics.fromMap({
        ..._map(metrics['collaboration'], 'collaboration'),
      }),
      lecturers: lecturerData is Map
          ? AdminLecturerMetrics.fromMap(
              Map<String, dynamic>.from(lecturerData),
            )
          : const AdminLecturerMetrics.unavailable(),
      invitations: _intMap(_map(metrics['invitations'], 'invitations')),
      competitions: AdminCompetitionMetrics.fromMap(
        _map(metrics['competitions'], 'competitions'),
      ),
    );
  }
}

class AdminMetricsSnapshot {
  const AdminMetricsSnapshot({required this.metrics, required this.fromCache});
  final AdminDashboardMetrics metrics;
  final bool fromCache;
}

class AdminProfileMetrics {
  const AdminProfileMetrics({
    required this.total,
    required this.complete,
    required this.byProgram,
    required this.bySkill,
    required this.byInterest,
  });
  final int total;
  final int complete;
  final Map<String, int> byProgram, bySkill, byInterest;

  factory AdminProfileMetrics.fromMap(Map<String, dynamic> data) =>
      AdminProfileMetrics(
        total: _int(data['total'], 'profiles.total'),
        complete: _int(data['complete'], 'profiles.complete'),
        byProgram: _intMap(_map(data['byProgram'], 'profiles.byProgram')),
        bySkill: _intMap(_map(data['bySkill'], 'profiles.bySkill')),
        byInterest: _intMap(_map(data['byInterest'], 'profiles.byInterest')),
      );
}

class AdminReadinessMetrics {
  const AdminReadinessMetrics({
    required this.active,
    required this.byActivityType,
    this.bySkill = const {},
  });
  final int active;
  final Map<String, int> byActivityType;
  final Map<String, int> bySkill;

  factory AdminReadinessMetrics.fromMap(Map<String, dynamic> data) =>
      AdminReadinessMetrics(
        active: _int(data['active'], 'readiness.active'),
        byActivityType: _intMap(
          _map(data['byActivityType'], 'readiness.byActivityType'),
        ),
        bySkill: data['bySkill'] is Map
            ? _intMap(Map<String, dynamic>.from(data['bySkill'] as Map))
            : const {},
      );
}

class AdminCollaborationMetrics {
  const AdminCollaborationMetrics({
    required this.teamNeeds,
    required this.lecturerActivities,
    required this.lecturerRequestedPositions,
    required this.filledPositions,
    required this.uniqueStudents,
    this.teamSkillDemand = const {},
    this.breakdownAvailable = false,
  });
  final int teamNeeds,
      lecturerActivities,
      lecturerRequestedPositions,
      filledPositions,
      uniqueStudents;
  final Map<String, int> teamSkillDemand;
  final bool breakdownAvailable;
  int get totalNeeds => teamNeeds + lecturerActivities;
  int get openLecturerPositions =>
      (lecturerRequestedPositions - filledPositions).clamp(
        0,
        lecturerRequestedPositions,
      );
  // Kept for schema-v1 dashboard consumers where requestedPositions combined
  // team and lecturer demand. New UI should prefer openLecturerPositions.
  int get openPositions => openLecturerPositions;

  factory AdminCollaborationMetrics.fromMap(Map<String, dynamic> data) =>
      AdminCollaborationMetrics(
        teamNeeds: _int(data['teamNeeds'], 'collaboration.teamNeeds'),
        lecturerActivities: _int(
          data['lecturerActivities'],
          'collaboration.lecturerActivities',
        ),
        lecturerRequestedPositions: data['lecturerRequestedPositions'] is int
            ? _int(
                data['lecturerRequestedPositions'],
                'collaboration.lecturerRequestedPositions',
              )
            : data['requestedPositions'] is int
            ? _int(
                data['requestedPositions'],
                'collaboration.requestedPositions',
              )
            : 0,
        filledPositions: _int(
          data['filledPositions'],
          'collaboration.filledPositions',
        ),
        uniqueStudents: _int(
          data['uniqueStudents'],
          'collaboration.uniqueStudents',
        ),
        teamSkillDemand: data['teamSkillDemand'] is Map
            ? _intMap(Map<String, dynamic>.from(data['teamSkillDemand'] as Map))
            : const {},
        breakdownAvailable: data['breakdownAvailable'] == true,
      );
}

class AdminLecturerMetrics {
  const AdminLecturerMetrics({
    required this.total,
    required this.activityCount,
    required this.activitiesByType,
    this.activeCount = 0,
    this.activitiesByMonth = const {},
    this.uniqueStudents = 0,
    this.requestedPositions = 0,
    this.filledPositions = 0,
    this.available = true,
  });

  const AdminLecturerMetrics.unavailable()
    : total = 0,
      activityCount = 0,
      activitiesByType = const {},
      activeCount = 0,
      activitiesByMonth = const {},
      uniqueStudents = 0,
      requestedPositions = 0,
      filledPositions = 0,
      available = false;

  final int total;
  final int activityCount;
  final int activeCount;
  final Map<String, int> activitiesByType;
  final Map<String, int> activitiesByMonth;
  final int uniqueStudents;
  final int requestedPositions;
  final int filledPositions;
  final bool available;

  factory AdminLecturerMetrics.fromMap(Map<String, dynamic> data) =>
      AdminLecturerMetrics(
        total: _int(data['total'], 'lecturers.total'),
        activityCount: _int(data['activityCount'], 'lecturers.activityCount'),
        activeCount: data['activeCount'] is int
            ? _int(data['activeCount'], 'lecturers.activeCount')
            : 0,
        activitiesByType: _intMap(
          _map(data['activitiesByType'], 'lecturers.activitiesByType'),
        ),
        activitiesByMonth: data['activitiesByMonth'] is Map
            ? _intMap(
                Map<String, dynamic>.from(data['activitiesByMonth'] as Map),
              )
            : const {},
        uniqueStudents: data['uniqueStudents'] is int
            ? _int(data['uniqueStudents'], 'lecturers.uniqueStudents')
            : 0,
        requestedPositions: data['requestedPositions'] is int
            ? _int(data['requestedPositions'], 'lecturers.requestedPositions')
            : 0,
        filledPositions: data['filledPositions'] is int
            ? _int(data['filledPositions'], 'lecturers.filledPositions')
            : 0,
      );
}

class AdminCompetitionMetrics {
  const AdminCompetitionMetrics({
    required this.total,
    required this.byStatus,
    required this.byCategory,
  });
  final int total;
  final Map<String, int> byStatus, byCategory;

  int get published => byStatus['published'] ?? 0;
  int get scheduled => byStatus['scheduled'] ?? 0;
  int get drafts => byStatus['draft'] ?? 0;

  factory AdminCompetitionMetrics.fromMap(Map<String, dynamic> data) =>
      AdminCompetitionMetrics(
        total: _int(data['total'], 'competitions.total'),
        byStatus: _intMap(_map(data['byStatus'], 'competitions.byStatus')),
        byCategory: _intMap(
          _map(data['byCategory'], 'competitions.byCategory'),
        ),
      );
}

Map<String, dynamic> _map(Object? value, String field) {
  if (value is! Map) throw FormatException('Ringkasan $field tidak valid.');
  return Map<String, dynamic>.from(value);
}

int _int(Object? value, String field) {
  if (value is! int || value < 0) {
    throw FormatException('Nilai $field pada ringkasan tidak valid.');
  }
  return value;
}

Map<String, int> _intMap(Map<String, dynamic> data) => {
  for (final entry in data.entries) entry.key: _int(entry.value, entry.key),
};
