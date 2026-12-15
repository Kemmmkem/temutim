import 'dart:async';

import '../models/faculty_invitation.dart';
import '../models/activity_membership.dart';

class FacultyInvitationProblem implements Exception {
  const FacultyInvitationProblem(this.message);
  final String message;
}

abstract class FacultyInvitationStore {
  Future<FacultyInvitation> send({
    required String lecturerUid,
    required String studentUid,
    required String activityId,
    required int expectedRevision,
    required int roleIndex,
    required String message,
  });
  Stream<List<FacultyInvitation>> watchSent(
    String lecturerUid, {
    int limit = 100,
  });
  Stream<List<FacultyInvitation>> watchIncoming(
    String studentUid, {
    int limit = 100,
  });
  Future<FacultyInvitation> decide({
    required String invitationId,
    required String studentUid,
    required FacultyDecision decision,
  });
  Stream<List<ActivityMembership>> watchMemberships(
    String lecturerUid,
    String activityId,
  );
}
