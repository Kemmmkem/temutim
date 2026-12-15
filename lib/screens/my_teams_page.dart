import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/preview_invitations.dart';
import '../models/team_invitation.dart';
import '../models/team_member.dart' as domain;
import '../models/team_need.dart';
import '../services/team_invitation_store.dart';
import '../services/team_repository.dart';
import '../widgets/student_navigation.dart';
import '../widgets/authenticated_brand_header.dart';
import 'candidate_recommendations_page.dart';
import 'competition_detail_page.dart';
import 'create_team_page.dart';
import 'invitations_page.dart';

class MyTeamsPage extends StatefulWidget {
  const MyTeamsPage({
    super.key,
    this.teams,
    required this.ownerName,
    this.initialCompetitionId,
    this.showJoinedPreview = false,
    this.previewSession,
    this.previewNeed,
    this.teamStore,
  });
  final TeamWorkspace? teams;
  final String ownerName;
  final String? initialCompetitionId;
  final bool showJoinedPreview;
  final InvitationPreviewSession? previewSession;
  final TeamNeed? previewNeed;
  final TeamInvitationStore? teamStore;
  @override
  State<MyTeamsPage> createState() => _MyTeamsPageState();
}

class _TeamDisplay {
  const _TeamDisplay(
    this.need, {
    this.joined = false,
    this.previewOnly = false,
    this.invitation,
  });
  final TeamNeed need;
  final bool joined, previewOnly;
  final TeamInvitation? invitation;
  String get id => joined
      ? invitation == null
            ? 'joined-preview'
            : 'joined-${need.id}'
      : need.competitionId;
}

class _TeamMember {
  const _TeamMember(
    this.name,
    this.role, {
    this.id = '',
    this.programStudy = '',
    this.me = false,
    this.leader = false,
  });
  final String id, name, role, programStudy;
  final bool me, leader;
  String get initials {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    return words
        .take(2)
        .map((word) => String.fromCharCode(word.runes.first))
        .join()
        .toUpperCase();
  }
}

class _PendingMember {
  const _PendingMember(this.id, this.name, this.role);
  final String id, name, role;
}

class _MyTeamsPageState extends State<MyTeamsPage> {
  final _scroll = ScrollController();
  final _fallbackSession = InvitationPreviewSession();
  StreamSubscription<List<TeamInvitation>>? _incomingSubscription;
  StreamSubscription<List<TeamInvitation>>? _sentSubscription;
  final Map<String, StreamSubscription<List<domain.TeamMember>>>
  _memberSubscriptions = {};
  final Map<String, List<domain.TeamMember>> _membersByNeed = {};
  List<TeamInvitation> _acceptedIncoming = const [];
  List<TeamInvitation> _sentInvitations = const [];
  String? _membershipError;
  bool _opening = false;
  late String? _selected = widget.showJoinedPreview
      ? 'joined-preview'
      : widget.initialCompetitionId;
  InvitationPreviewSession get _session =>
      widget.teams?.invitationPreview ??
      widget.previewSession ??
      _fallbackSession;
  String get _owner =>
      widget.ownerName.trim().isEmpty ? 'Kamu' : widget.ownerName.trim();
  List<_TeamDisplay> get _choices {
    final choices = [
      for (final need in widget.teams?.items ?? <TeamNeed>[])
        _TeamDisplay(need),
    ];
    final preview = widget.previewNeed;
    if (preview != null && !choices.any((c) => c.id == preview.competitionId)) {
      choices.add(_TeamDisplay(preview, previewOnly: true));
    }
    if (_session.decision() == PreviewDecision.accepted) {
      choices.add(
        _TeamDisplay(
          TeamNeed(
            competitionId: 'Business',
            name: 'Tim Nusantara',
            role: 'Riset & analisis',
            additionalMembers: 2,
            skills: ['Pitching'],
          ),
          joined: true,
          previewOnly: true,
        ),
      );
    }
    for (final invitation in _acceptedIncoming) {
      if (choices.any((choice) => choice.need.id == invitation.teamNeedId)) {
        continue;
      }
      final options = teamOptionsFor(
        competitionId: invitation.competitionName,
        category: invitation.competitionName,
      );
      choices.add(
        _TeamDisplay(
          TeamNeed(
            id: invitation.teamNeedId,
            ownerUserId: invitation.senderUserId,
            competitionId: invitation.competitionName,
            competitionCategory: invitation.competitionName,
            name: invitation.teamName,
            role: invitation.neededRole,
            additionalMembers: math.max(1, options.max - 1),
            skills: invitation.neededSkills.isEmpty
                ? const ['Riset']
                : invitation.neededSkills,
          ),
          joined: true,
          invitation: invitation,
        ),
      );
    }
    return choices;
  }

  _TeamDisplay? get _current {
    final choices = _choices;
    return choices.where((c) => c.id == _selected).firstOrNull ??
        choices.firstOrNull;
  }

  @override
  void initState() {
    super.initState();
    _session.studentName = _owner;
    widget.teams?.addListener(_update);
    _session.addListener(_update);
    _bindMemberships();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.teams?.load().whenComplete(_syncMemberSubscriptions);
      }
    });
  }

  @override
  void didUpdateWidget(covariant MyTeamsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _session.studentName = _owner;
    final oldSession =
        oldWidget.teams?.invitationPreview ??
        oldWidget.previewSession ??
        _fallbackSession;
    if (oldWidget.teams != widget.teams) {
      oldWidget.teams?.removeListener(_update);
      widget.teams?.addListener(_update);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.teams?.load();
      });
    }
    if (oldSession != _session) {
      oldSession.removeListener(_update);
      _session.addListener(_update);
    }
    if (oldWidget.teamStore != widget.teamStore ||
        oldWidget.teams?.uid != widget.teams?.uid) {
      _bindMemberships();
    }
  }

  void _update() {
    _syncMemberSubscriptions();
    if (mounted) setState(() {});
  }

  void _bindMemberships() {
    _incomingSubscription?.cancel();
    _sentSubscription?.cancel();
    for (final subscription in _memberSubscriptions.values) {
      subscription.cancel();
    }
    _memberSubscriptions.clear();
    _membersByNeed.clear();
    _acceptedIncoming = const [];
    _sentInvitations = const [];
    _membershipError = null;
    final store = widget.teamStore;
    final uid = widget.teams?.uid;
    if (store == null || uid == null || uid.isEmpty) return;
    _incomingSubscription = store.watchIncoming(uid).listen((items) {
      if (!mounted) return;
      setState(() {
        _acceptedIncoming = items
            .where((item) => item.status == TeamInvitationStatus.accepted)
            .toList(growable: false);
        _membershipError = null;
      });
      _syncMemberSubscriptions();
    }, onError: _membershipFailed);
    _sentSubscription = store.watchSent(uid).listen((items) {
      if (!mounted) return;
      setState(() {
        _sentInvitations = items;
        _membershipError = null;
      });
    }, onError: _membershipFailed);
    _syncMemberSubscriptions();
  }

  void _membershipFailed(Object error) {
    if (!mounted) return;
    setState(() {
      _membershipError = error is TeamInvitationProblem
          ? error.message
          : 'Anggota tim belum dapat dimuat. Coba lagi.';
    });
  }

  void _syncMemberSubscriptions() {
    final store = widget.teamStore;
    if (store == null) return;
    final ids = <String>{
      for (final need in widget.teams?.items ?? const <TeamNeed>[])
        if (need.id.isNotEmpty) need.id,
      for (final invitation in _acceptedIncoming) invitation.teamNeedId,
    };
    for (final id in ids) {
      if (_memberSubscriptions.containsKey(id)) continue;
      _memberSubscriptions[id] = store.watchMembers(id).listen((items) {
        if (!mounted) return;
        setState(() {
          _membersByNeed[id] = items;
          _membershipError = null;
        });
      }, onError: _membershipFailed);
    }
    final obsolete = _memberSubscriptions.keys
        .where((id) => !ids.contains(id))
        .toList(growable: false);
    for (final id in obsolete) {
      _memberSubscriptions.remove(id)?.cancel();
      _membersByNeed.remove(id);
    }
  }

  @override
  void dispose() {
    widget.teams?.removeListener(_update);
    _session.removeListener(_update);
    _incomingSubscription?.cancel();
    _sentSubscription?.cancel();
    for (final subscription in _memberSubscriptions.values) {
      subscription.cancel();
    }
    _fallbackSession.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _back([String? tab]) {
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context, tab);
  }

  void _destination(String? tab) {
    if (mounted && tab != null && tab != 'Tim') _back(tab);
  }

  Future<void> _edit(TeamNeed team) async {
    if (_opening || widget.teams == null) return;
    _opening = true;
    try {
      final result = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => CreateTeamPage(
            competition: team.competition,
            teams: widget.teams,
          ),
        ),
      );
      _destination(result);
    } finally {
      _opening = false;
    }
  }

  Future<void> _recommend(TeamNeed team) async {
    if (_opening) return;
    _opening = true;
    RecommendationDestination? result;
    try {
      result = await Navigator.push<RecommendationDestination>(
        context,
        MaterialPageRoute(
          builder: (_) => CandidateRecommendationsPage(
            need: team,
            invitationSession: _session,
            teams: widget.teams,
            liveCandidates: widget.teamStore != null,
          ),
        ),
      );
    } finally {
      _opening = false;
    }
    if (!mounted) return;
    if (result == RecommendationDestination.editNeeds) {
      await _edit(team);
    } else {
      _destination(result?.tab);
    }
  }

  Future<void> _inbox({bool sent = false}) async {
    if (_opening) return;
    _opening = true;
    try {
      final result = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => InvitationsPage(
            session: _session,
            teams: widget.teams,
            initialSent: sent,
            studentUid: widget.teams?.uid,
            teamStore: widget.teamStore,
          ),
        ),
      );
      _destination(result);
    } finally {
      _opening = false;
    }
  }

  Future<void> _competition(TeamNeed team) async {
    if (_opening) return;
    _opening = true;
    try {
      final result = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => CompetitionDetailPage(
            competition: team.competition,
            teams: widget.teams,
          ),
        ),
      );
      _destination(result);
    } finally {
      _opening = false;
    }
  }

  TextStyle _style(
    double size,
    double line,
    double s, {
    Color color = homeInk,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontSize: size * s,
    height: line / size,
    color: color,
    fontWeight: weight,
  );
  Widget _text(
    String text,
    double size,
    double line,
    double s, {
    Color color = homeInk,
    FontWeight weight = FontWeight.w400,
  }) => Text(
    text,
    style: _style(size, line, s, color: color, weight: weight),
  );
  Widget _gap(double h, double s) => SizedBox(height: h * s);
  Widget _asset(String name, double size, double s, {Color color = homeInk}) =>
      Image.asset(
        'assets/temutim/$name.png',
        width: size * s,
        height: size * s,
        color: color,
        excludeFromSemantics: true,
      );
  Widget _heading(String title, double s) =>
      _text(title, 18, 24, s, weight: FontWeight.w600);
  Widget _badge(String label, double s) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      constraints: BoxConstraints(minWidth: 142 * s, minHeight: 28 * s),
      padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 5 * s),
      decoration: BoxDecoration(
        color: homePink,
        borderRadius: BorderRadius.circular(20 * s),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: _style(12, 18, s, color: homeRed),
      ),
    ),
  );
  Widget _button(String label, double s, VoidCallback? action, {Key? key}) =>
      FilledButton(
        key: key,
        onPressed: action,
        style: FilledButton.styleFrom(
          backgroundColor: homeRed,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: Size.fromHeight(50 * s),
          padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 12 * s),
          shape: const StadiumBorder(),
        ),
        child: _text(
          label,
          16,
          24,
          s,
          color: action == null ? homeMuted : Colors.white,
          weight: FontWeight.w600,
        ),
      );

  Future<void> _member(_TeamMember member, _TeamDisplay team, double s) async {
    if (_opening) return;
    _opening = true;
    void close(BuildContext ctx) {
      if (ctx.mounted && ModalRoute.of(ctx)?.isCurrent == true) {
        Navigator.pop(ctx);
      }
    }

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .94,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28 * s)),
        ),
        builder: (ctx) => SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24 * s,
              24 * s,
              24 * s,
              math.max(34 * s, MediaQuery.paddingOf(ctx).bottom),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: _heading('Anggota tim', s)),
                    IconButton(
                      tooltip: 'Tutup ringkasan anggota',
                      onPressed: () => close(ctx),
                      icon: _asset('detail-close', 20, s),
                    ),
                  ],
                ),
                _gap(16, s),
                _heading(member.name, s),
                _gap(4, s),
                _text(
                  member.me
                      ? (team.previewOnly
                            ? 'Mahasiswa UPI · Simulasi'
                            : 'Mahasiswa UPI · Profilmu')
                      : team.previewOnly
                      ? 'Manajemen · UPI · Data contoh'
                      : member.programStudy.isEmpty
                      ? 'Mahasiswa UPI'
                      : member.programStudy,
                  12,
                  18,
                  s,
                  color: homeMuted,
                ),
                _gap(24, s),
                _text('Kontribusi di tim', 13, 20, s, weight: FontWeight.w500),
                _gap(8, s),
                _text(member.role, 14, 22, s),
                _gap(16, s),
                _text(
                  member.me
                      ? 'Peran yang kamu pilih untuk berkontribusi dalam tim.'
                      : team.previewOnly
                      ? 'Menyusun strategi serta membagi kontribusi anggota untuk studi kasus.'
                      : 'Kontribusi anggota berasal dari kebutuhan tim yang tersimpan.',
                  14,
                  22,
                  s,
                  color: homeMuted,
                ),
                _gap(20, s),
                _text('Skill pendukung', 13, 20, s, weight: FontWeight.w500),
                _gap(8, s),
                _text(
                  member.me
                      ? 'Lihat skill yang sudah kamu isi di Profil.'
                      : team.previewOnly
                      ? 'Analisis bisnis dan pitching · contoh.'
                      : member.role,
                  14,
                  22,
                  s,
                  color: homeMuted,
                ),
                _gap(20, s),
                _text(
                  team.previewOnly
                      ? 'Ringkasan simulasi · tidak mengubah anggota tim di server.'
                      : 'Informasi peranmu berasal dari kebutuhan tim yang tersimpan.',
                  12,
                  18,
                  s,
                  color: homeMuted,
                ),
                _gap(20, s),
                _button('Tutup', s, () => close(ctx)),
              ],
            ),
          ),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  Widget _memberRow(
    _TeamMember member,
    _TeamDisplay team,
    double s,
  ) => Material(
    color: homeSurface,
    borderRadius: BorderRadius.circular(20 * s),
    child: InkWell(
      key: ValueKey(
        member.me ? 'team-member-self' : 'team-member-${member.id}',
      ),
      onTap: () => _member(member, team, s),
      borderRadius: BorderRadius.circular(20 * s),
      child: Container(
        constraints: BoxConstraints(minHeight: 94 * s),
        padding: EdgeInsets.all(16 * s),
        child: Row(
          children: [
            Container(
              width: 44 * s,
              height: 44 * s,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: homePink,
                borderRadius: BorderRadius.circular(15 * s),
              ),
              child: _text(member.initials, 16, 24, s, color: homeRed),
            ),
            SizedBox(width: 12 * s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _text(
                    member.me ? '${member.name} · Kamu' : member.name,
                    16,
                    24,
                    s,
                    weight: FontWeight.w600,
                  ),
                  _gap(4, s),
                  _text(member.role, 12, 18, s, color: homeMuted),
                  _gap(4, s),
                  _text(
                    '${member.leader ? 'Ketua' : 'Anggota'} · Bergabung${team.previewOnly ? ' · contoh' : ''}',
                    12,
                    18,
                    s,
                    color: homeRed,
                  ),
                ],
              ),
            ),
            SizedBox(width: 8 * s),
            _asset('team-chevron', 20, s, color: homeMuted),
          ],
        ),
      ),
    ),
  );

  List<_TeamMember> _membersFor(_TeamDisplay team) {
    if (widget.teamStore == null || team.previewOnly) {
      return team.joined
          ? [
              const _TeamMember(
                'Maya Putri',
                'Strategi bisnis',
                id: 'maya-preview',
                leader: true,
              ),
              _TeamMember(_owner, 'Riset', id: 'self-preview', me: true),
            ]
          : [
              _TeamMember(
                _owner,
                team.need.role,
                id: 'self-preview',
                me: true,
                leader: true,
              ),
            ];
    }
    final stored = _membersByNeed[team.need.id] ?? const <domain.TeamMember>[];
    if (team.joined) {
      final invitation = team.invitation!;
      return [
        _TeamMember(
          invitation.senderName,
          'Ketua tim',
          id: invitation.senderUserId,
          leader: true,
        ),
        for (final member in stored)
          _TeamMember(
            member.fullName,
            member.programStudyId.isEmpty
                ? 'Anggota tim'
                : member.programStudyId,
            id: member.userId,
            programStudy: member.programStudyId,
            me: member.userId == widget.teams?.uid,
          ),
      ];
    }
    return [
      _TeamMember(
        _owner,
        team.need.role,
        id: widget.teams?.uid ?? 'self',
        me: true,
        leader: true,
      ),
      for (final member in stored)
        _TeamMember(
          member.fullName,
          member.programStudyId.isEmpty ? 'Anggota tim' : member.programStudyId,
          id: member.userId,
          programStudy: member.programStudyId,
        ),
    ];
  }

  List<_PendingMember> _pendingFor(_TeamDisplay team) {
    if (widget.teamStore != null && !team.previewOnly) {
      return _sentInvitations
          .where(
            (item) =>
                item.teamNeedId == team.need.id &&
                item.status == TeamInvitationStatus.pending,
          )
          .map(
            (item) => _PendingMember(
              item.id,
              item.recipientName,
              item.neededRole.isEmpty ? 'Menunggu jawaban' : item.neededRole,
            ),
          )
          .toList(growable: false);
    }
    if (team.joined) return const [];
    return _session.sent
        .where((item) => item.need.competitionId == team.need.competitionId)
        .map(
          (item) => _PendingMember(
            item.candidate.id,
            item.candidate.name,
            item.candidate.skills.first,
          ),
        )
        .toList(growable: false);
  }

  Widget _content(_TeamDisplay team, double s) {
    final need = team.need;
    final options = teamOptionsFor(
      competitionId: need.competitionId,
      category: need.competition.category,
    );
    final pending = _pendingFor(team);
    final members = _membersFor(team);
    final count = members.length;
    final joinedCount = need.joinedMembersFromTotal(count);
    final missing = math.max(0, need.additionalMembers - joinedCount);
    final full = need.isFullAtTotalMembers(count);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const ValueKey('team-identity-hero'),
          padding: EdgeInsets.all(20 * s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24 * s),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF781D32), Color(0xFFCE263F), Color(0xFFED8294)],
              stops: [0, .65, 1],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _text(
                team.joined
                    ? team.previewOnly
                          ? 'KAMU ANGGOTA TIM · CONTOH'
                          : 'KAMU ANGGOTA TIM'
                    : team.previewOnly
                    ? 'TIM CONTOH'
                    : 'KAMU KETUA TIM',
                12,
                18,
                s,
                color: Colors.white,
              ),
              _gap(8, s),
              _text(
                need.name,
                28,
                36,
                s,
                color: Colors.white,
                weight: FontWeight.w600,
              ),
              _gap(8, s),
              _text(need.competition.name, 14, 22, s, color: Colors.white),
              _gap(20, s),
              _badge('Masih dibentuk', s),
            ],
          ),
        ),
        _gap(16, s),
        _text(
          team.previewOnly
              ? 'Tim & keanggotaan contoh · tidak disimpan di server.'
              : team.joined
              ? '$count anggota · Kamu anggota tim'
              : '$count anggota · Kamu pembuat tim',
          12,
          18,
          s,
          color: homeMuted,
        ),
        _gap(24, s),
        Container(
          padding: EdgeInsets.all(16 * s),
          decoration: homeCardDecoration(large: true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _text(
                      'Anggota bergabung',
                      13,
                      20,
                      s,
                      weight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(width: 12 * s),
                  _text(
                    '$joinedCount/${need.additionalMembers}',
                    16,
                    24,
                    s,
                    color: homeRed,
                    weight: FontWeight.w600,
                  ),
                ],
              ),
              _gap(12, s),
              ClipRRect(
                borderRadius: BorderRadius.circular(3 * s),
                child: LinearProgressIndicator(
                  key: const ValueKey('team-readiness'),
                  value: need.additionalMembers == 0
                      ? 1
                      : math.min(1, joinedCount / need.additionalMembers),
                  minHeight: 6 * s,
                  color: homeRed,
                  backgroundColor: homeBorder,
                  semanticsLabel:
                      'Anggota bergabung, $joinedCount dari ${need.additionalMembers} anggota yang dibutuhkan',
                ),
              ),
              _gap(12, s),
              _text(
                full
                    ? 'Kebutuhan anggota sudah terpenuhi.'
                    : 'Butuh $missing anggota lagi untuk\nmemenuhi kebutuhan tim.',
                14,
                22,
                s,
              ),
              _gap(8, s),
              _text(
                'Syarat lomba: ${options.min}–${options.max} anggota, termasuk kamu.',
                12,
                18,
                s,
                color: homeMuted,
              ),
            ],
          ),
        ),
        _gap(24, s),
        _heading('Anggota tim · $count', s),
        _gap(12, s),
        for (var index = 0; index < members.length; index++) ...[
          if (index > 0) _gap(12, s),
          _memberRow(members[index], team, s),
        ],
        _gap(24, s),
        _heading('Undangan menunggu · ${pending.length}', s),
        _gap(12, s),
        if (pending.isEmpty)
          Container(
            padding: EdgeInsets.all(16 * s),
            decoration: BoxDecoration(
              color: homeSurface,
              borderRadius: BorderRadius.circular(20 * s),
            ),
            child: _text(
              team.previewOnly
                  ? 'Tidak ada undangan menunggu\ndalam contoh tim ini.'
                  : team.joined
                  ? 'Tidak ada undangan menunggu\ndalam tim ini.'
                  : widget.teamStore == null
                  ? 'Belum ada undangan contoh dikirim\nuntuk tim ini.'
                  : 'Belum ada undangan menunggu\nuntuk tim ini.',
              14,
              22,
              s,
              color: homeMuted,
            ),
          )
        else ...[
          for (final invitation in pending) ...[
            Material(
              color: Colors.white,
              elevation: 1,
              shadowColor: homeCardShadowColor,
              shape: homeCardShape(large: true),
              child: InkWell(
                key: ValueKey('team-pending-${invitation.id}'),
                onTap: () => _inbox(sent: true),
                borderRadius: BorderRadius.circular(20 * s),
                child: Container(
                  constraints: BoxConstraints(minHeight: 98 * s),
                  padding: EdgeInsets.all(16 * s),
                  child: Row(
                    children: [
                      Container(
                        width: 44 * s,
                        height: 44 * s,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: homeSurface,
                          borderRadius: BorderRadius.circular(15 * s),
                        ),
                        child: _text(
                          String.fromCharCode(invitation.name.runes.first)
                              .toUpperCase(),
                          16,
                          24,
                          s,
                          color: homeMuted,
                        ),
                      ),
                      SizedBox(width: 12 * s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _text(
                              invitation.name,
                              16,
                              24,
                              s,
                              weight: FontWeight.w600,
                            ),
                            _gap(4, s),
                            _text(invitation.role, 12, 18, s, color: homeMuted),
                            _gap(4, s),
                            _text(
                              widget.teamStore == null
                                  ? 'Belum menjadi anggota · contoh'
                                  : 'Belum menjadi anggota',
                              12,
                              18,
                              s,
                              color: homeMuted,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8 * s),
                      _asset('team-chevron', 20, s, color: homeMuted),
                    ],
                  ),
                ),
              ),
            ),
            _gap(12, s),
          ],
          _text(
            'Undangan menunggu tidak dihitung\nsebagai anggota yang sudah bergabung.',
            12,
            18,
            s,
            color: homeMuted,
          ),
        ],
        _gap(24, s),
        _heading('Kontribusi yang dibutuhkan', s),
        _gap(12, s),
        Wrap(
          spacing: 8 * s,
          runSpacing: 8 * s,
          children: [
            for (final skill in need.skills)
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 14 * s,
                  vertical: 6 * s,
                ),
                decoration: BoxDecoration(
                  color: homePink,
                  borderRadius: BorderRadius.circular(18 * s),
                ),
                child: _text(skill, 12, 18, s, color: homeRed),
              ),
          ],
        ),
        if (team.joined) ...[
          _gap(12, s),
          _text(
            'Koordinasikan pembagian peran dengan ketua.\nAnggota lain tetap perlu menerima undangan.',
            14,
            22,
            s,
            color: homeMuted,
          ),
        ],
        _gap(20, s),
        TextButton(
          onPressed: () => _competition(need),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              studentIcon('trophy', 18 * s, color: homeRed),
              SizedBox(width: 8 * s),
              _text('Lihat detail lomba', 13, 20, s, color: homeRed),
            ],
          ),
        ),
        if (!team.previewOnly && !team.joined)
          TextButton(
            key: ValueKey('edit-team-${need.competitionId}'),
            onPressed: () => _edit(need),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _asset('team-pencil', 18, s, color: homeRed),
                SizedBox(width: 8 * s),
                Flexible(
                  child: _text('Ubah kebutuhan tim', 13, 20, s, color: homeRed),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _empty(double s) => Padding(
    padding: EdgeInsets.symmetric(vertical: 24 * s),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        studentIcon('users', 48 * s, color: homeRed),
        _gap(20, s),
        Text(
          'Belum ada tim',
          textAlign: TextAlign.center,
          style: _style(22, 30, s, weight: FontWeight.w600),
        ),
        _gap(8, s),
        Text(
          'Pilih lomba, lalu tentukan kebutuhan timmu.',
          textAlign: TextAlign.center,
          style: _style(14, 22, s, color: homeMuted),
        ),
        _gap(24, s),
        _button('Jelajahi lomba', s, () => _back('Lomba')),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
    ),
    child: Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final s = constraints.maxWidth / 390, teams = widget.teams;
          final team = _current, choices = _choices;
          final full =
              team != null &&
              !team.joined &&
              team.need.isFullAtTotalMembers(_membersFor(team).length);
          final loading = teams?.loading == true,
              error = teams?.error ?? _membershipError;
          return Column(
            children: [
              SizedBox(height: MediaQuery.viewPaddingOf(context).top + 32),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: AuthenticatedBrandHeader(
                  role: AuthenticatedHeaderRole.student,
                ),
              ),
              const SizedBox(height: authenticatedHeaderContentGap),
              SizedBox(
                height: 64 * s,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16 * s),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali',
                        onPressed: () => _back(),
                        constraints: BoxConstraints.tightFor(
                          width: 44 * s,
                          height: 44 * s,
                        ),
                        icon: _asset('detail-back', 20, s),
                      ),
                      SizedBox(width: 8 * s),
                      Expanded(
                        child: Text(
                          'Tim saya',
                          style: _style(18, 24, s, weight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Buka undangan tim',
                        onPressed: () => _inbox(sent: team?.joined != true),
                        constraints: BoxConstraints.tightFor(
                          width: 44 * s,
                          height: 44 * s,
                        ),
                        icon: _asset('home-mail', 20, s, color: homeRed),
                      ),
                    ],
                  ),
                ),
              ),
              if (choices.length > 1 && !widget.showJoinedPreview)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 24 * s),
                  child: Row(
                    children: [
                      for (final choice in choices)
                        Padding(
                          padding: EdgeInsets.only(right: 8 * s),
                          child: ChoiceChip(
                            key: ValueKey('team-choice-${choice.id}'),
                            selected: team?.id == choice.id,
                            selectedColor: homePink,
                            backgroundColor: homeSurface,
                            showCheckmark: false,
                            side: BorderSide(
                              color: team?.id == choice.id
                                  ? homeRed
                                  : homeBorder,
                            ),
                            label: _text(
                              choice.joined
                                  ? choice.previewOnly
                                        ? 'Tim undangan · contoh'
                                        : choice.need.name
                                  : choice.need.name,
                              12,
                              18,
                              s,
                              color: team?.id == choice.id
                                  ? homeRed
                                  : homeMuted,
                            ),
                            onSelected: (_) {
                              if (_opening) return;
                              setState(() => _selected = choice.id);
                              if (_scroll.hasClients) _scroll.jumpTo(0);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await teams?.load(refresh: true);
                  },
                  child: SingleChildScrollView(
                    key: const ValueKey('my-team-scroll'),
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(24 * s, 8 * s, 24 * s, 24 * s),
                    child: loading
                        ? Padding(
                            padding: EdgeInsets.all(24 * s),
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : error != null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _text(error, 14, 22, s, color: homeRed),
                              TextButton(
                                onPressed: () => teams!.load(refresh: true),
                                child: const Text('Muat ulang tim'),
                              ),
                            ],
                          )
                        : team == null
                        ? _empty(s)
                        : _content(team, s),
                  ),
                ),
              ),
              if (team != null && !loading && error == null)
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: homeBorder)),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 24 * s,
                    vertical: 13 * s,
                  ),
                  child: _button(
                    team.previewOnly || team.joined
                        ? 'Lihat lomba'
                        : full
                        ? 'Tim sudah penuh'
                        : 'Cari anggota',
                    s,
                    team.previewOnly || team.joined
                        ? () => _competition(team.need)
                        : full
                        ? null
                        : () => _recommend(team.need),
                    key: ValueKey(
                      team.previewOnly
                          ? 'joined-team-competition'
                          : 'recommend-team-${team.need.competitionId}',
                    ),
                  ),
                ),
              StudentNavigation(
                selected: 'Tim',
                onSelected: (tab) {
                  if (tab != 'Tim') _back(tab);
                },
                scale: s,
              ),
              SizedBox(
                height: math.max(
                  34 * s,
                  MediaQuery.viewPaddingOf(context).bottom,
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
