import 'package:flutter/material.dart';

import '../models/student_profile.dart';
import '../services/account_service.dart';
import '../services/profile_repository.dart';
import 'profile_page.dart';
import 'student_home.dart';
import '../services/team_repository.dart';

class StudentAreaPage extends StatefulWidget {
  const StudentAreaPage({
    super.key,
    required this.user,
    this.initialNim = '',
    this.repository,
    this.drafts,
    this.teamRepository,
  });
  final AccountUser user;
  final String initialNim;
  final ProfileRepository? repository;
  final ProfileDraftStore? drafts;
  final TeamRepository? teamRepository;
  @override
  State<StudentAreaPage> createState() => _StudentAreaPageState();
}

class _StudentAreaPageState extends State<StudentAreaPage> {
  late final ProfileRepository _repository =
      widget.repository ?? FirebaseProfileRepository();
  late final _teams = TeamWorkspace(
    uid: widget.user.uid,
    repository: widget.teamRepository ?? FirebaseTeamRepository(),
  );
  StudentProfile? _profile;
  bool _loading = true, _editing = false;
  @override
  void initState() {
    super.initState();
    _restoreProfile();
  }

  @override
  void dispose() {
    _teams.dispose();
    super.dispose();
  }

  Future<void> _restoreProfile() async {
    try {
      final saved = await _repository.load(widget.user.uid);
      if (mounted) setState(() => _profile = saved);
    } catch (_) {
      // The existing editor handles retry, errors and locally retained drafts.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final complete = _profile?.isComplete == true;
    return IndexedStack(
      index: !complete || _editing ? 0 : 1,
      children: [
        ProfilePage(
          user: widget.user,
          initialNim: widget.initialNim,
          repository: _repository,
          drafts: widget.drafts,
          onHome: _profile?.isComplete == true
              ? () {
                  FocusScope.of(context).unfocus();
                  setState(() => _editing = false);
                }
              : null,
          onSaved: (saved) => setState(() {
            _profile = saved;
            _editing = false;
          }),
        ),
        if (complete)
          StudentHomePage(
            profile: _profile!,
            teams: _teams,
            onProfile: () => setState(() => _editing = true),
          ),
      ],
    );
  }
}
