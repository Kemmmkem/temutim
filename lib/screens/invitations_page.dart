import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/competition_preview.dart';
import '../models/preview_invitations.dart';
import '../services/team_repository.dart';
import '../services/team_invitation_store.dart';
import '../widgets/student_navigation.dart';
import 'candidate_detail_page.dart';
import 'competition_detail_page.dart';
import 'my_teams_page.dart';
import 'student_activity_page.dart';
import '../services/faculty_invitation_store.dart';
import '../widgets/faculty_invitation_list.dart';
import '../widgets/team_invitation_list.dart';

class InvitationsPage extends StatefulWidget {
  const InvitationsPage({
    super.key,
    required this.session,
    this.teams,
    this.initialSent = false,
    this.studentUid,
    this.facultyStore,
    this.teamStore,
  });
  final InvitationPreviewSession session;
  final TeamWorkspace? teams;
  final bool initialSent;
  final String? studentUid;
  final FacultyInvitationStore? facultyStore;
  final TeamInvitationStore? teamStore;
  @override
  State<InvitationsPage> createState() => _InvitationsPageState();
}

class _InvitationsPageState extends State<InvitationsPage> {
  String? get _studentUid =>
      widget.studentUid ?? widget.teams?.facultyStudentUid;
  late String _tab = widget.initialSent ? 'Terkirim' : 'Masuk';
  final _scroll = ScrollController();
  bool _opening = false;
  @override
  void initState() {
    super.initState();
    widget.session.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.session.removeListener(_changed);
    _scroll.dispose();
    super.dispose();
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
  Widget _copy(
    String value,
    double size,
    double line,
    double s, {
    Color color = homeInk,
    FontWeight weight = FontWeight.w400,
  }) => Text(
    value,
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

  void _back([String? tab]) {
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context, tab);
  }

  void _closeSheet(BuildContext ctx, [bool? answer]) {
    if (ctx.mounted && ModalRoute.of(ctx)?.isCurrent == true) {
      Navigator.pop(ctx, answer);
    }
  }

  Widget _button(
    String label,
    double s,
    VoidCallback action, {
    bool secondary = false,
    Key? key,
  }) => FilledButton(
    key: key,
    onPressed: action,
    style: FilledButton.styleFrom(
      backgroundColor: secondary ? homeSurface : homeRed,
      foregroundColor: secondary ? homeInk : Colors.white,
      elevation: 0,
      minimumSize: Size(0, 48 * s),
      padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 12 * s),
      shape: const StadiumBorder(),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: _style(
        secondary ? 13 : 16,
        24,
        s,
        color: secondary ? homeInk : Colors.white,
        weight: FontWeight.w600,
      ),
    ),
  );

  Future<void> _decide(bool accept, double s) async {
    if (_opening) return;
    final faculty = _tab == 'Dosen';
    if (widget.session.decision(faculty: faculty) != PreviewDecision.pending) {
      return;
    }
    _opening = true;
    try {
      final confirmed = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.white,
        isScrollControlled: true,
        useSafeArea: true,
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
                    Expanded(
                      child: _copy(
                        accept ? 'Terima undangan?' : 'Tolak undangan?',
                        18,
                        24,
                        s,
                        weight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup konfirmasi keputusan',
                      onPressed: () => _closeSheet(ctx),
                      icon: _asset('detail-close', 20, s),
                    ),
                  ],
                ),
                _gap(16, s),
                _copy(
                  accept
                      ? (faculty
                            ? 'Pada contoh ini, kamu menerima ajakan riset literatur dari Dr. Raka Pratama.'
                            : 'Pada contoh ini, kamu bergabung sebagai Riset di Tim Nusantara untuk Business Case Challenge.')
                      : (faculty
                            ? 'Pada contoh ini, kamu tidak bergabung dengan kegiatan dosen ini.'
                            : 'Pada contoh ini, kamu tidak bergabung dengan Tim Nusantara. Kamu tetap bisa mencari tim atau lomba lainnya.'),
                  14,
                  22,
                  s,
                ),
                _gap(16, s),
                _copy(
                  'Simulasi prototype · tidak mengirim jawaban nyata atau mengubah data tersimpan.',
                  12,
                  18,
                  s,
                  color: homeMuted,
                ),
                _gap(24, s),
                _button(
                  accept ? 'Ya, terima' : 'Ya, tolak',
                  s,
                  () => _closeSheet(ctx, true),
                  key: const ValueKey('invitation-decision-confirm'),
                ),
                _gap(8, s),
                TextButton(
                  onPressed: () => _closeSheet(ctx, false),
                  child: _copy('Batal', 13, 20, s, color: homeRed),
                ),
              ],
            ),
          ),
        ),
      );
      if (mounted && confirmed == true) {
        widget.session.decide(
          accept ? PreviewDecision.accepted : PreviewDecision.rejected,
          faculty: faculty,
        );
      }
    } finally {
      _opening = false;
    }
  }

  void _select(String tab) {
    if (_opening || tab == _tab) return;
    setState(() => _tab = tab);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _candidate(SentPreviewInvitation invitation) async {
    if (_opening) return;
    _opening = true;
    try {
      final destination = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => CandidateDetailPage(
            candidate: invitation.candidate,
            need: invitation.need,
            previewPending: true,
            invitationSession: widget.session,
            teams: widget.teams,
          ),
        ),
      );
      if (mounted && destination != null) _back(destination);
    } finally {
      _opening = false;
    }
  }

  Future<void> _team({
    SentPreviewInvitation? invitation,
    bool joined = false,
  }) async {
    if (_opening) return;
    _opening = true;
    try {
      final destination = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => MyTeamsPage(
            teams: widget.teams,
            ownerName: widget.session.studentName,
            previewSession: widget.session,
            previewNeed: invitation?.need,
            initialCompetitionId: invitation?.need.competitionId,
            showJoinedPreview: joined,
            teamStore: widget.teamStore,
          ),
        ),
      );
      if (mounted && destination != null) _back(destination);
    } finally {
      _opening = false;
    }
  }

  Future<void> _competition() async {
    if (_opening) return;
    _opening = true;
    try {
      final destination = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => CompetitionDetailPage(
            competition: competitionPreviews.first,
            teams: widget.teams,
          ),
        ),
      );
      if (mounted && destination != null) _back(destination);
    } finally {
      _opening = false;
    }
  }

  Widget _identity(String name, String initials, String programme, double s) =>
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: 52 * s),
        child: Row(
          children: [
            Container(
              width: 48 * s,
              height: 48 * s,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: homePink,
                borderRadius: BorderRadius.circular(16 * s),
              ),
              child: _copy(
                initials,
                16,
                24,
                s,
                color: homeRed,
                weight: FontWeight.w500,
              ),
            ),
            SizedBox(width: 12 * s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _copy(name, 16, 24, s, weight: FontWeight.w600),
                  _gap(4, s),
                  _copy(programme, 12, 18, s, color: homeMuted),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _badge(String label, double s) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      constraints: BoxConstraints(minWidth: 134 * s, minHeight: 30 * s),
      padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 6 * s),
      decoration: BoxDecoration(
        color: homePink,
        borderRadius: BorderRadius.circular(18 * s),
      ),
      child: _copy(label, 12, 18, s, color: homeRed),
    ),
  );

  Widget _card(double s, List<Widget> children, {Key? key}) => Container(
    key: key,
    padding: EdgeInsets.all(20 * s),
    decoration: homeCardDecoration(large: true),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget _note(String title, String body, double s, {bool waiting = false}) =>
      Container(
        padding: EdgeInsets.all(16 * s),
        decoration: BoxDecoration(
          color: homePink,
          borderRadius: BorderRadius.circular(20 * s),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _asset(
                  waiting ? 'invitation-clock' : 'invitation-info',
                  20,
                  s,
                  color: homeRed,
                ),
                SizedBox(width: 8 * s),
                Expanded(
                  child: _copy(title, 13, 20, s, weight: FontWeight.w500),
                ),
              ],
            ),
            _gap(8, s),
            _copy(body, 14, 22, s, color: homeMuted),
          ],
        ),
      );

  Widget _incoming(double s, bool faculty) {
    final decision = widget.session.decision(faculty: faculty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          s,
          [
            _identity(
              faculty ? 'Dr. Raka Pratama' : 'Maya Putri',
              faculty ? 'RP' : 'MP',
              faculty ? 'Dosen UPI' : 'Manajemen · UPI',
              s,
            ),
            _gap(20, s),
            _copy(
              faculty ? 'Mengundangmu ke kegiatan' : 'Mengundangmu ke',
              12,
              18,
              s,
              color: homeMuted,
            ),
            _gap(4, s),
            _copy(
              faculty
                  ? 'Kajian literatur\npembelajaran digital'
                  : 'Tim Nusantara',
              18,
              24,
              s,
              weight: FontWeight.w600,
            ),
            _gap(6, s),
            _copy(
              faculty ? 'Karya ilmiah' : 'Business Case Challenge',
              14,
              22,
              s,
            ),
            _gap(16, s),
            _badge(
              faculty ? 'Peranmu · Riset literatur' : 'Peranmu · Riset',
              s,
            ),
            _gap(16, s),
            _copy(
              faculty
                  ? '“Selamat siang, saya ingin mengundang Anda untuk membantu kegiatan ini sesuai peran yang dipilih. Apakah Anda bersedia berdiskusi mengenai kontribusi dan jadwalnya?”'
                  : '“Kami mencari anggota untuk riset pasar dan menyusun insight bisnis.”',
              14,
              22,
              s,
              color: homeMuted,
            ),
            _gap(16, s),
            _copy(
              faculty
                  ? '2 Nov – 14 Des 2026\n4 jam / minggu · Daring · jadwal contoh'
                  : 'Hari ini · 09.20 · waktu contoh',
              12,
              18,
              s,
              color: homeMuted,
            ),
            _gap(20, s),
            if (decision == PreviewDecision.pending)
              Row(
                children: [
                  Expanded(
                    child: _button(
                      'Tolak',
                      s,
                      () => _decide(false, s),
                      secondary: true,
                      key: const ValueKey('invitation-reject'),
                    ),
                  ),
                  SizedBox(width: 12 * s),
                  Expanded(
                    child: _button(
                      'Terima',
                      s,
                      () => _decide(true, s),
                      key: const ValueKey('invitation-accept'),
                    ),
                  ),
                ],
              )
            else ...[
              _badge(
                decision == PreviewDecision.accepted
                    ? 'Diterima · contoh'
                    : 'Ditolak · contoh',
                s,
              ),
              _gap(12, s),
              _copy(
                decision == PreviewDecision.accepted
                    ? (faculty
                          ? 'Kamu menerima ajakan riset dalam simulasi ini. Mahasiswa lain menjawab undangannya masing-masing.'
                          : 'Kamu bergabung sebagai Riset dalam simulasi ini. Anggota lain tetap perlu menerima undangannya masing-masing.')
                    : 'Kamu tidak bergabung dalam contoh ini. Profil dan data tim aslimu tetap sama.',
                14,
                22,
                s,
                color: homeMuted,
              ),
            ],
          ],
          key: ValueKey(
            faculty ? 'faculty-invitation-card' : 'incoming-invitation-card',
          ),
        ),
        if (faculty && decision == PreviewDecision.accepted) ...[
          _gap(16, s),
          _button(
            'Lihat kegiatan',
            s,
            () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const StudentActivityPage()),
            ),
            key: const ValueKey('accepted-faculty-activity'),
          ),
        ],
        if (!faculty && decision == PreviewDecision.accepted) ...[
          _gap(16, s),
          _button(
            'Lihat tim',
            s,
            () => _team(joined: true),
            key: const ValueKey('joined-team-preview'),
          ),
        ],
        _gap(20, s),
        _note(
          decision == PreviewDecision.accepted
              ? 'Siap berkolaborasi'
              : 'Kamu yang memutuskan',
          'Keputusan ini hanya contoh prototype. Tidak mengubah keanggotaan atau data tersimpan.',
          s,
        ),
        _gap(16, s),
        if (!faculty)
          TextButton(
            onPressed: _competition,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                studentIcon('trophy', 18 * s, color: homeRed),
                SizedBox(width: 8 * s),
                _copy('Lihat detail lomba', 13, 20, s, color: homeRed),
              ],
            ),
          ),
        if (decision != PreviewDecision.pending)
          TextButton(
            onPressed: () => widget.session.decide(
              PreviewDecision.pending,
              faculty: faculty,
            ),
            child: _copy('Ulangi contoh', 12, 18, s, color: homeMuted),
          ),
      ],
    );
  }

  Widget _outgoing(double s) {
    final invitations = widget.session.sent;
    if (invitations.isEmpty) {
      return _card(s, [
        _copy('Belum ada undangan contoh.', 18, 24, s, weight: FontWeight.w600),
        _gap(12, s),
        _copy(
          'Buka Detail kandidat, lalu konfirmasi Undang ke Tim untuk mencoba alurnya. Status contoh tersimpan selama sesi aplikasi ini.',
          14,
          22,
          s,
          color: homeMuted,
        ),
      ]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final invitation in invitations) ...[
          _card(s, [
            _identity(
              invitation.candidate.name,
              invitation.candidate.initials,
              invitation.candidate.programme,
              s,
            ),
            _gap(20, s),
            _copy('Untuk timmu', 12, 18, s, color: homeMuted),
            _gap(4, s),
            _copy(invitation.need.name, 18, 24, s, weight: FontWeight.w600),
            _gap(6, s),
            _copy(invitation.need.competition.name, 14, 22, s),
            _gap(16, s),
            _badge('Menunggu jawaban', s),
            _gap(12, s),
            _copy(
              'Belum menjadi anggota tim.\nKandidat perlu menerima undanganmu.',
              14,
              22,
              s,
              color: homeMuted,
            ),
            _gap(16, s),
            _copy(
              'Undangan contoh · tidak dikirim nyata',
              12,
              18,
              s,
              color: homeMuted,
            ),
            _gap(20, s),
            TextButton(
              key: ValueKey('sent-candidate-${invitation.candidate.id}'),
              onPressed: () => _candidate(invitation),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  studentIcon('userround', 18 * s, color: homeRed),
                  SizedBox(width: 8 * s),
                  _copy('Lihat kandidat', 13, 20, s, color: homeRed),
                ],
              ),
            ),
            _gap(8, s),
            TextButton(
              key: ValueKey('sent-team-${invitation.candidate.id}'),
              onPressed: () => _team(invitation: invitation),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  studentIcon('users', 18 * s, color: homeRed),
                  SizedBox(width: 8 * s),
                  _copy('Lihat timmu', 13, 20, s, color: homeRed),
                ],
              ),
            ),
          ], key: ValueKey('sent-invitation-${invitation.candidate.id}')),
          _gap(20, s),
        ],
        _note(
          'Beri waktu untuk menjawab',
          'Kandidat dapat menerima atau menolak. Undangan terkirim belum memastikan keanggotaan atau kelengkapan tim.',
          s,
          waiting: true,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final s = constraints.maxWidth / 390;
          final sent = _tab == 'Terkirim', faculty = _tab == 'Dosen';
          return Column(
            children: [
              SizedBox(
                height: math.max(44 * s, MediaQuery.paddingOf(context).top),
              ),
              Container(
                constraints: BoxConstraints(minHeight: 64 * s),
                padding: EdgeInsets.symmetric(horizontal: 16 * s),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali dari undangan',
                      onPressed: () => _back(),
                      constraints: BoxConstraints.tightFor(
                        width: 44 * s,
                        height: 44 * s,
                      ),
                      icon: _asset('detail-back', 20, s),
                    ),
                    SizedBox(width: 8 * s),
                    Expanded(
                      child: _copy(
                        'Undangan',
                        18,
                        24,
                        s,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24 * s, 8 * s, 24 * s, 16 * s),
                child: Container(
                  padding: EdgeInsets.all(4 * s),
                  decoration: BoxDecoration(
                    color: homeSurface,
                    borderRadius: BorderRadius.circular(28 * s),
                  ),
                  child: Row(
                    children: [
                      for (final tab in ['Masuk', 'Terkirim', 'Dosen'])
                        Expanded(
                          child: Semantics(
                            selected: tab == _tab,
                            button: true,
                            child: InkWell(
                              key: ValueKey('invitation-tab-$tab'),
                              onTap: () => _select(tab),
                              borderRadius: BorderRadius.circular(24 * s),
                              child: Container(
                                constraints: BoxConstraints(minHeight: 40 * s),
                                alignment: Alignment.center,
                                padding: EdgeInsets.symmetric(
                                  vertical: 10 * s,
                                  horizontal: 2 * s,
                                ),
                                decoration: BoxDecoration(
                                  color: tab == _tab ? Colors.white : null,
                                  borderRadius: BorderRadius.circular(24 * s),
                                ),
                                child: _copy(
                                  tab,
                                  13,
                                  20,
                                  s,
                                  color: tab == _tab ? homeRed : homeMuted,
                                  weight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('invitations-scroll'),
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(24 * s, 12 * s, 24 * s, 24 * s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (sent || faculty) ...[
                        _copy(
                          sent ? 'Menunggu jawaban.' : 'Ada tempat untukmu.',
                          28,
                          36,
                          s,
                          weight: FontWeight.w600,
                        ),
                        _gap(8, s),
                        _copy(
                          sent
                              ? 'Pantau undangan yang sudah kamu\nkirim kepada calon anggota tim.'
                              : 'Lihat ajakan dosen untuk riset\ndan pengabdian masyarakat.',
                          14,
                          22,
                          s,
                          color: homeMuted,
                        ),
                        _gap(16, s),
                        _copy(
                          faculty && _studentUid != null
                              ? 'Undangan dari akun dosen · tersimpan di Supabase'
                              : _studentUid != null && widget.teamStore != null
                              ? 'Undangan tim · tersimpan di Supabase'
                              : 'Data contoh · simulasi prototype',
                          12,
                          18,
                          s,
                          color: homeMuted,
                        ),
                        _gap(24, s),
                      ],
                      if (!faculty &&
                          _studentUid != null &&
                          widget.teamStore != null)
                        TeamInvitationList(
                          uid: _studentUid!,
                          sent: sent,
                          store: widget.teamStore,
                        )
                      else if (sent)
                        _outgoing(s)
                      else if (faculty && _studentUid != null)
                        FacultyInvitationList(
                          uid: _studentUid!,
                          lecturer: false,
                          store: widget.facultyStore,
                        )
                      else
                        _incoming(s, faculty),
                    ],
                  ),
                ),
              ),
              StudentNavigation(
                selected: 'Tim',
                scale: s,
                onSelected: _back,
                showInvitationShortcut: false,
              ),
              SizedBox(
                height: math.max(34 * s, MediaQuery.paddingOf(context).bottom),
              ),
            ],
          );
        },
      ),
    ),
  );
}
