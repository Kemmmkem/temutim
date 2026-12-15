import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_profile.dart';
import '../services/account_service.dart';
import '../services/profile_repository.dart';
import 'profile_page.dart';
import 'account_settings_page.dart';
import '../services/notification_preferences.dart';
import '../services/competition_availability.dart';
import 'my_profile_page.dart';
import 'competition_explore_page.dart';
import 'my_teams_page.dart';
import 'invitations_page.dart';
import 'student_home.dart';
import 'faculty_availability_page.dart';
import '../services/team_repository.dart';
import '../services/competition_repository.dart';
import '../services/supabase_competition_repository.dart';
import '../services/supabase_account_service.dart';
import '../services/supabase_team_invitation_store.dart';
import '../services/team_invitation_store.dart';
import '../models/team_invitation.dart';
import '../models/faculty_invitation.dart';
import '../services/faculty_invitation_store.dart';
import '../services/supabase_faculty_invitation_store.dart';

class StudentAreaPage extends StatefulWidget {
  const StudentAreaPage({
    super.key,
    required this.user,
    this.initialNim = '',
    this.repository,
    this.drafts,
    this.teamRepository,
    this.accounts,
    this.notificationPreferences,
    this.availability,
    this.competitionRepository,
    this.teamInvitationStore,
    this.facultyInvitationStore,
    this.preview = false,
  });
  final AccountUser user;
  final String initialNim;
  final ProfileRepository? repository;
  final ProfileDraftStore? drafts;
  final TeamRepository? teamRepository;
  final AccountService? accounts;
  final NotificationPreferenceStore? notificationPreferences;
  final CompetitionAvailabilityStore? availability;
  final CompetitionRepository? competitionRepository;
  final TeamInvitationStore? teamInvitationStore;
  final FacultyInvitationStore? facultyInvitationStore;
  final bool preview;
  @override
  State<StudentAreaPage> createState() => _StudentAreaPageState();
}

class _StudentAreaPageState extends State<StudentAreaPage> {
  late final ProfileRepository _repository =
      widget.repository ??
      (widget.preview
          ? PreviewProfileRepository()
          : SupabaseProfileRepository(client: Supabase.instance.client));
  late final _teams = TeamWorkspace(
    uid: widget.user.uid,
    facultyStudentUid: widget.preview ? null : widget.user.uid,
    repository:
        widget.teamRepository ??
        (widget.preview
            ? PreviewTeamRepository()
            : SupabaseTeamRepository(client: Supabase.instance.client)),
  );
  late final CompetitionRepository? _competitions = widget.preview
      ? widget.competitionRepository
      : widget.competitionRepository ??
            SupabaseCompetitionRepository(client: Supabase.instance.client);
  late final TeamInvitationStore? _teamInvitations =
      widget.teamInvitationStore ??
      (widget.preview
          ? null
          : SupabaseTeamInvitationStore(client: Supabase.instance.client));
  late final FacultyInvitationStore? _facultyInvitations =
      widget.facultyInvitationStore ??
      (widget.preview
          ? null
          : SupabaseFacultyInvitationStore(client: Supabase.instance.client));
  StreamSubscription<List<TeamInvitation>>? _teamInvitationSubscription;
  StreamSubscription<List<FacultyInvitation>>? _facultyInvitationSubscription;
  int _pendingTeamInvitations = 0, _pendingFacultyInvitations = 0;
  int get _pendingInvitationCount =>
      _pendingTeamInvitations + _pendingFacultyInvitations;
  StudentProfile? _profile;
  bool _loading = true, _editing = false, _summary = false, _opening = false;
  @override
  void initState() {
    super.initState();
    if (!widget.user.isLecturer && widget.user.emailVerified) {
      _watchPendingInvitations();
      _restoreProfile();
    }
  }

  @override
  void dispose() {
    _teamInvitationSubscription?.cancel();
    _facultyInvitationSubscription?.cancel();
    _teams.dispose();
    super.dispose();
  }

  void _watchPendingInvitations() {
    final teamStore = _teamInvitations;
    if (teamStore != null) {
      _teamInvitationSubscription = teamStore
          .watchIncoming(widget.user.uid)
          .listen((rows) {
            if (!mounted) return;
            setState(() {
              _pendingTeamInvitations = rows.where((row) => row.pending).length;
            });
          }, onError: (_) {});
    }
    final facultyStore = _facultyInvitations;
    if (facultyStore != null) {
      _facultyInvitationSubscription = facultyStore
          .watchIncoming(widget.user.uid)
          .listen((rows) {
            if (!mounted) return;
            setState(() {
              _pendingFacultyInvitations = rows
                  .where((row) => row.status == FacultyDecision.pending)
                  .length;
            });
          }, onError: (_) {});
    }
  }

  Future<void> _navigate(String destination) async {
    if (destination == 'Profil') {
      setState(() {
        _editing = false;
        _summary = true;
      });
      return;
    }
    if (destination == 'Beranda') {
      FocusScope.of(context).unfocus();
      setState(() {
        _editing = false;
        _summary = false;
      });
      return;
    }
    if (_opening || _profile == null) return;
    _opening = true;
    String? next;
    if (destination == 'Pengaturan') {
      try {
        next = await Navigator.push<String>(
          context,
          MaterialPageRoute(
            builder: (_) => AccountSettingsPage(
              user: widget.user,
              profile: _profile!,
              accounts:
                  widget.accounts ??
                  SupabaseAccountService(client: Supabase.instance.client),
              preferences: widget.notificationPreferences,
              availability: widget.availability,
            ),
          ),
        );
      } finally {
        _opening = false;
      }
      if (mounted && next != null) await _navigate(next);
      return;
    }
    try {
      _teams.invitationPreview.studentName = _profile!.fullName;
      next = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => destination == 'Undangan'
              ? InvitationsPage(
                  studentUid: widget.preview ? null : widget.user.uid,
                  session: _teams.invitationPreview,
                  teams: _teams,
                  teamStore: _teamInvitations,
                  facultyStore: _facultyInvitations,
                )
              : destination == 'Tim'
              ? MyTeamsPage(
                  teams: _teams,
                  ownerName: _profile!.fullName,
                  teamStore: _teamInvitations,
                )
              : CompetitionExplorePage(
                  teams: _teams,
                  ownerName: _profile!.fullName,
                  repository: _competitions,
                  teamStore: _teamInvitations,
                ),
        ),
      );
    } finally {
      _opening = false;
    }
    if (mounted && next != null) await _navigate(next);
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

  Future<void> _openFacultyAvailability() async {
    if (_opening || _profile == null) return;
    _opening = true;
    try {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              FacultyAvailabilityPage(user: widget.user, profile: _profile!),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.user.isLecturer || !widget.user.emailVerified) {
      return const Scaffold(
        body: Center(
          child: Text('Halaman ini memerlukan akun mahasiswa terverifikasi.'),
        ),
      );
    }
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final complete = _profile?.isComplete == true;
    final summaryVisible = _summary && !_editing;
    return PopScope(
      canPop: !summaryVisible,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && summaryVisible) _navigate('Beranda');
      },
      child: IndexedStack(
        index: !complete || _editing
            ? 0
            : _summary
            ? 2
            : 1,
        children: [
          ProfilePage(
            user: widget.user,
            initialNim: widget.initialNim,
            repository: _repository,
            drafts: widget.drafts,
            onHome: _profile?.isComplete == true
                ? () {
                    FocusScope.of(context).unfocus();
                    setState(() {
                      _editing = false;
                      _summary = false;
                    });
                  }
                : null,
            editingExisting: complete && _editing,
            onCancel: () => setState(() {
              _editing = false;
              _summary = true;
            }),
            onRestored: (saved, hasDraft) {
              if (_profile?.isComplete == true || !saved.isComplete) return;
              setState(() {
                _profile = saved;
                _editing = hasDraft;
                _summary = false;
              });
            },
            onSaved: (saved) => setState(() {
              _summary = complete;
              _profile = saved;
              _editing = false;
            }),
          ),
          if (complete)
            StudentHomePage(
              profile: _profile!,
              teams: _teams,
              competitionRepository: _competitions,
              teamStore: _teamInvitations,
              onProfile: () => _navigate('Profil'),
              onInvitations: () => _navigate('Undangan'),
              invitationCount: _pendingInvitationCount,
              onFacultyAvailability: _openFacultyAvailability,
            ),
          if (complete)
            MyProfilePage(
              profile: _profile!,
              user: widget.user,
              onEdit: () => setState(() {
                _editing = true;
                _summary = false;
              }),
              onNavigate: _navigate,
              onInvitations: () => _navigate('Undangan'),
              onSettings: () => _navigate('Pengaturan'),
            ),
        ],
      ),
    );
  }
}
