import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

import 'lecturer_activity.dart';
import 'lecturer_candidate_preview.dart';

class LecturerPreviewInvitation {
  const LecturerPreviewInvitation(
    this.activity,
    this.candidate,
    this.role,
    this.message,
  );
  final LecturerActivity activity;
  final LecturerCandidatePreview candidate;
  final ActivityRole role;
  final String message;
}

/// Fictional session simulations. No network, persistence or membership changes.
class LecturerInvitationPreviewSession extends ChangeNotifier {
  final _sent = <(String, String), LecturerPreviewInvitation>{};
  bool _disposed = false;
  List<LecturerPreviewInvitation> get sent => List.unmodifiable(_sent.values);
  LecturerPreviewInvitation? pendingFor(
    String activityId,
    String candidateId,
  ) => _sent[(activityId, candidateId)];
  bool send(
    LecturerActivity activity,
    LecturerCandidatePreview candidate,
    String roleId,
    String message,
  ) {
    final text = message.trim();
    if (_disposed ||
        pendingFor(activity.id, candidate.id) != null ||
        !activity.isValid ||
        !candidate.eligibleFor(activity) ||
        text.isEmpty ||
        text.characters.length > 1000) {
      return false;
    }
    final roles = candidate
        .matchingRoles(activity)
        .where((r) => r.id == roleId);
    if (roles.isEmpty) return false;
    final offered = roles.first;
    // Capture the reviewed brief and role so later form edits cannot change it.
    ActivityRole freeze(ActivityRole r) => r.skillIds.isEmpty
        ? r
        : ActivityRole.custom(
            id: r.id,
            title: r.title,
            quantity: r.quantity,
            skillIds: List.unmodifiable(r.skillIds),
          );
    final snapshot = LecturerActivity(
      id: activity.id,
      kind: activity.kind,
      title: activity.title,
      description: activity.description,
      studentCount: activity.studentCount,
      startDate: activity.startDate,
      endDate: activity.hasCustomSchedule ? activity.endDate : null,
      hoursPerWeek: activity.hoursPerWeek,
      workMode: activity.workMode,
      revision: activity.revision,
      createdAt: activity.createdAt,
      updatedAt: activity.updatedAt,
      roleGroups: activity.roleGroups == null
          ? null
          : List.unmodifiable(activity.roleGroups!.map(freeze)),
    );
    _sent[(activity.id, candidate.id)] = LecturerPreviewInvitation(
      snapshot,
      candidate,
      freeze(offered),
      text,
    );
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _sent.clear();
    super.dispose();
  }
}
