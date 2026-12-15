class AdminCollaborationReport {
  const AdminCollaborationReport({
    required this.totalNeeds,
    required this.requestedPositions,
    required this.filledPositions,
    required this.uniqueStudents,
    required this.pendingInvitations,
  });

  final int totalNeeds;
  final int requestedPositions;
  final int filledPositions;
  final int uniqueStudents;
  final int pendingInvitations;

  int get openPositions =>
      (requestedPositions - filledPositions).clamp(0, requestedPositions);

  factory AdminCollaborationReport.fromRecords({
    required Iterable<Map<String, Object?>> teamNeeds,
    required Iterable<Map<String, Object?>> lecturerActivities,
    required Iterable<Map<String, Object?>> rosters,
    required Iterable<String> memberStudentIds,
    required Iterable<Map<String, Object?>> invitations,
  }) {
    final needs = teamNeeds.toList();
    final activities = lecturerActivities.toList();
    final requested =
        needs.fold<int>(
          0,
          (sum, row) => sum + _nonNegativeInt(row['additionalMembers']),
        ) +
        activities.fold<int>(
          0,
          (sum, row) => sum + _nonNegativeInt(row['studentCount']),
        );
    final filled = rosters.fold<int>(
      0,
      (sum, row) => sum + _nonNegativeInt(row['acceptedCount']),
    );
    final pending = invitations.where((row) {
      final value = row['status'];
      return value == 'pending' || value == 'sent';
    }).length;
    return AdminCollaborationReport(
      totalNeeds: needs.length + activities.length,
      requestedPositions: requested,
      filledPositions: filled.clamp(0, requested),
      uniqueStudents: memberStudentIds
          .where((id) => id.isNotEmpty)
          .toSet()
          .length,
      pendingInvitations: pending,
    );
  }
}

int _nonNegativeInt(Object? value) => value is int && value > 0 ? value : 0;
