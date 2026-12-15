import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/team_invitation.dart';
import 'package:temutim/models/team_member.dart';

void main() {
  test('decodes invitation status, safe snapshots and decision time', () {
    final invitation = TeamInvitation.fromDatabaseRow({
      'id': 'invitation-1',
      'team_need_id': 'need-1',
      'sender_user_id': 'sender-1',
      'recipient_user_id': 'recipient-1',
      'sender_name': 'Aji Hidayat',
      'recipient_name': 'Fikhry Ramadhan',
      'recipient_program_study_id': 'bisnis-digital',
      'team_name': 'Tim Nusantara',
      'competition_name': 'Business Case',
      'needed_role': 'Riset & analisis',
      'needed_skills': ['Riset', 'Pitching'],
      'status': 'accepted',
      'created_at': '2026-11-17T08:00:00.000Z',
      'updated_at': '2026-11-17T09:00:00.000Z',
      'decided_at': '2026-11-17T09:00:00.000Z',
    });

    expect(invitation.status, TeamInvitationStatus.accepted);
    expect(invitation.pending, isFalse);
    expect(invitation.neededSkills, ['Riset', 'Pitching']);
    expect(invitation.senderName, 'Aji Hidayat');
    expect(invitation.decidedAt, isNotNull);
  });

  test('unknown invitation status is treated as pending defensively', () {
    final invitation = TeamInvitation.fromDatabaseRow({
      'id': 'invitation-2',
      'team_need_id': 'need-1',
      'sender_user_id': 'sender-1',
      'recipient_user_id': 'recipient-1',
      'status': 'future-status',
      'created_at': '2026-11-17T08:00:00.000Z',
      'updated_at': '2026-11-17T08:00:00.000Z',
    });

    expect(invitation.status, TeamInvitationStatus.pending);
    expect(invitation.pending, isTrue);
    expect(invitation.decidedAt, isNull);
  });

  test('decodes accepted member snapshots without private identity fields', () {
    final member = TeamMember.fromDatabaseRow({
      'team_need_id': 'need-1',
      'user_id': 'recipient-1',
      'invitation_id': 'invitation-1',
      'full_name': 'Fikhry Ramadhan',
      'program_study_id': 'bisnis-digital',
      'joined_at': '2026-11-17T09:00:00.000Z',
    });

    expect(member.teamNeedId, 'need-1');
    expect(member.userId, 'recipient-1');
    expect(member.fullName, 'Fikhry Ramadhan');
    expect(member.programStudyId, 'bisnis-digital');
  });
}
