import 'package:flutter/foundation.dart';

import 'candidate_preview.dart';
import 'team_need.dart';

enum PreviewDecision { pending, accepted, rejected }

class SentPreviewInvitation {
  const SentPreviewInvitation(this.candidate, this.need);
  final CandidatePreview candidate;
  final TeamNeed need;
}

/// Account-session examples only. No persistence, network or membership changes.
class InvitationPreviewSession extends ChangeNotifier {
  InvitationPreviewSession({this.studentName = 'Mahasiswa contoh'});
  String studentName;
  final _sent = <String, SentPreviewInvitation>{};
  final _decisions = <bool, PreviewDecision>{};
  bool _disposed = false;

  List<SentPreviewInvitation> get sent => List.unmodifiable(_sent.values);
  bool hasSent(String candidateId) => _sent.containsKey(candidateId);
  PreviewDecision decision({bool faculty = false}) =>
      _decisions[faculty] ?? PreviewDecision.pending;

  bool send(CandidatePreview candidate, TeamNeed need) {
    if (_disposed || hasSent(candidate.id)) return false;
    _sent[candidate.id] = SentPreviewInvitation(candidate, need);
    notifyListeners();
    return true;
  }

  void decide(PreviewDecision value, {bool faculty = false}) {
    if (_disposed || decision(faculty: faculty) == value) return;
    _decisions[faculty] = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sent.clear();
    _decisions.clear();
    super.dispose();
  }
}
