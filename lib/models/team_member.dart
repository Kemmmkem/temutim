class TeamMember {
  const TeamMember({
    required this.teamNeedId,
    required this.userId,
    required this.invitationId,
    required this.fullName,
    required this.programStudyId,
    required this.joinedAt,
  });

  final String teamNeedId, userId, invitationId, fullName, programStudyId;
  final DateTime joinedAt;

  factory TeamMember.fromDatabaseRow(Map<String, dynamic> row) => TeamMember(
    teamNeedId: row['team_need_id'] as String,
    userId: row['user_id'] as String,
    invitationId: row['invitation_id'] as String,
    fullName: row['full_name'] as String? ?? 'Mahasiswa',
    programStudyId: row['program_study_id'] as String? ?? '',
    joinedAt: DateTime.parse(row['joined_at'] as String).toLocal(),
  );
}
