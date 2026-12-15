import '../models/team_invitation.dart';
import '../models/team_member.dart';

class TeamInvitationProblem implements Exception {
  const TeamInvitationProblem(this.message);
  final String message;
}

abstract class TeamInvitationStore {
  Future<TeamInvitation> send({
    required String teamNeedId,
    required String recipientUserId,
  });
  Future<TeamInvitation> decide({
    required String invitationId,
    required bool accept,
  });
  Stream<List<TeamInvitation>> watchIncoming(String uid);
  Stream<List<TeamInvitation>> watchSent(String uid);
  Stream<List<TeamMember>> watchMembers(String teamNeedId);
}
