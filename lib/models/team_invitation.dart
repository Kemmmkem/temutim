enum TeamInvitationStatus { pending, accepted, rejected }

class TeamInvitation {
  const TeamInvitation({
    required this.id,
    required this.teamNeedId,
    required this.senderUserId,
    required this.recipientUserId,
    required this.senderName,
    required this.recipientName,
    required this.recipientProgramStudyId,
    required this.teamName,
    required this.competitionName,
    required this.neededRole,
    required this.neededSkills,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.decidedAt,
  });

  final String id, teamNeedId, senderUserId, recipientUserId;
  final String senderName, recipientName, recipientProgramStudyId;
  final String teamName, competitionName, neededRole;
  final List<String> neededSkills;
  final TeamInvitationStatus status;
  final DateTime createdAt, updatedAt;
  final DateTime? decidedAt;

  bool get pending => status == TeamInvitationStatus.pending;

  factory TeamInvitation.fromDatabaseRow(Map<String, dynamic> row) {
    final rawStatus = row['status'] as String? ?? 'pending';
    return TeamInvitation(
      id: row['id'] as String,
      teamNeedId: row['team_need_id'] as String,
      senderUserId: row['sender_user_id'] as String,
      recipientUserId: row['recipient_user_id'] as String,
      senderName: row['sender_name'] as String? ?? 'Mahasiswa',
      recipientName: row['recipient_name'] as String? ?? 'Mahasiswa',
      recipientProgramStudyId:
          row['recipient_program_study_id'] as String? ?? '',
      teamName: row['team_name'] as String? ?? 'Tim',
      competitionName: row['competition_name'] as String? ?? 'Lomba kampus',
      neededRole: row['needed_role'] as String? ?? '',
      neededSkills: List<String>.from(
        row['needed_skills'] as List? ?? const [],
      ),
      status: TeamInvitationStatus.values.firstWhere(
        (value) => value.name == rawStatus,
        orElse: () => TeamInvitationStatus.pending,
      ),
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
      decidedAt: row['decided_at'] == null
          ? null
          : DateTime.parse(row['decided_at'] as String).toLocal(),
    );
  }
}
