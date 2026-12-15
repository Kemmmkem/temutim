import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/lecturer_candidate_preview.dart';
import '../models/lecturer_activity.dart';
import '../models/lecturer_invitation_preview.dart';
import '../models/lecturer_portfolio_preview.dart';
import '../widgets/lecturer_ui.dart';
import '../widgets/authenticated_brand_header.dart';
import '../widgets/temutim_design_system.dart';
import '../widgets/student_navigation.dart';
import 'lecturer_invite_page.dart';
import '../services/faculty_invitation_store.dart';

class LecturerCandidateDetailPage extends StatefulWidget {
  const LecturerCandidateDetailPage({
    super.key,
    required this.candidate,
    this.activity,
    this.invitationSession,
    this.lecturerUid,
    this.invitationStore,
  }) : assert((activity == null) == (invitationSession == null));
  final LecturerCandidatePreview candidate;
  final LecturerActivity? activity;
  final LecturerInvitationPreviewSession? invitationSession;
  final String? lecturerUid;
  final FacultyInvitationStore? invitationStore;
  @override
  State<LecturerCandidateDetailPage> createState() =>
      _LecturerCandidateDetailPageState();
}

class _LecturerCandidateDetailPageState
    extends State<LecturerCandidateDetailPage> {
  final _scroll = ScrollController();
  final _portfolio = GlobalKey();
  bool _previewOpen = false, _closing = false;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _finish([String? destination]) {
    if (_closing ||
        _previewOpen ||
        !ModalRoute.of(context)!.isCurrent ||
        !Navigator.of(context).canPop()) {
      return;
    }
    _closing = true;
    Navigator.of(context).pop(destination);
  }

  void _seePortfolio() {
    final target = _portfolio.currentContext;
    if (target != null && !_previewOpen && !_closing) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 350),
        alignment: 0,
      );
    }
  }

  Future<void> _invite() async {
    if (_previewOpen ||
        _closing ||
        widget.activity == null ||
        widget.invitationSession == null) {
      return;
    }
    _previewOpen = true;
    String? destination;
    try {
      destination = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => LecturerInvitePage(
            activity: widget.activity!,
            candidate: widget.candidate,
            session: widget.invitationSession!,
            lecturerUid: widget.lecturerUid,
            invitationStore: widget.invitationStore,
          ),
        ),
      );
    } finally {
      _previewOpen = false;
    }
    if (!mounted) return;
    setState(() {});
    if (destination != null) _finish(destination);
  }

  Widget _copy(
    String value,
    double s, {
    double size = 14,
    double line = 22,
    Color color = homeInk,
    FontWeight weight = FontWeight.w400,
  }) => Text(
    value,
    style: lecturerText(size * s, line * s, color: color, weight: weight),
  );
  Widget _heading(String value, double s) =>
      _copy(value, s, size: 18, line: 24, weight: FontWeight.w600);
  Widget _gap(double h, double s) => SizedBox(height: h * s);
  Widget _asset(String name, double size, double s, Color color) => Image.asset(
    'assets/temutim/$name.png',
    width: size * s,
    height: size * s,
    color: color,
    excludeFromSemantics: true,
  );
  Widget _action(String label, VoidCallback callback, double s, {Key? key}) =>
      FilledButton(
        key: key,
        onPressed: callback,
        style: FilledButton.styleFrom(
          backgroundColor: homeRed,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: Size(0, 44 * s),
          padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 10 * s),
          shape: const StadiumBorder(),
          textStyle: lecturerText(16 * s, 24 * s, weight: FontWeight.w600),
        ),
        child: Text(label, textAlign: TextAlign.center),
      );

  String _date(String iso) {
    final d = DateTime.parse(iso);
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _openPortfolio(LecturerPortfolioPreview file) async {
    if (_previewOpen || _closing) return;
    _previewOpen = true;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        barrierColor: homeInk.withValues(alpha: .45),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (c) {
          final s = math.min(MediaQuery.sizeOf(c).width / 390, 1.2);
          bool closing = false;
          void close() {
            if (closing || !ModalRoute.of(c)!.isCurrent) return;
            closing = true;
            Navigator.pop(c);
          }

          return SizedBox(
            height: math.min(744 * s, MediaQuery.sizeOf(c).height * .92),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24 * s,
                24 * s,
                24 * s,
                math.max(34 * s, MediaQuery.paddingOf(c).bottom),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: _heading('Portofolio mahasiswa', s)),
                      IconButton(
                        tooltip: 'Tutup portofolio',
                        onPressed: close,
                        icon: lecturerIcon('x', 20 * s),
                      ),
                    ],
                  ),
                  _gap(16, s),
                  Container(
                    padding: EdgeInsets.all(20 * s),
                    decoration: BoxDecoration(
                      color: homeSurface,
                      border: Border.all(color: homeBorder),
                      borderRadius: BorderRadius.circular(20 * s),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _copy(
                          'PORTOFOLIO',
                          s,
                          size: 12,
                          line: 18,
                          color: homeRed,
                        ),
                        _gap(12, s),
                        _heading(file.title, s),
                        _gap(8, s),
                        _copy(
                          widget.candidate.name,
                          s,
                          size: 12,
                          line: 18,
                          color: homeMuted,
                        ),
                        _gap(20, s),
                        _copy(file.summary, s),
                        _gap(20, s),
                        _copy(
                          'Kontribusi',
                          s,
                          size: 13,
                          line: 20,
                          weight: FontWeight.w600,
                        ),
                        _gap(8, s),
                        for (final item in file.contributions)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _copy('• ', s, color: homeMuted),
                              Expanded(child: _copy(item, s, color: homeMuted)),
                            ],
                          ),
                      ],
                    ),
                  ),
                  _gap(16, s),
                  _copy(file.filename, s, size: 12, line: 18, color: homeMuted),
                  _gap(8, s),
                  _copy(
                    'Pratinjau contoh · bukan file asli.',
                    s,
                    size: 12,
                    line: 18,
                    color: homeMuted,
                  ),
                  _gap(20, s),
                  _action('Kembali ke profil', close, s),
                ],
              ),
            ),
          );
        },
      );
    } finally {
      _previewOpen = false;
    }
  }

  Widget _file(LecturerPortfolioPreview file, int index, double s) => Padding(
    padding: EdgeInsets.only(bottom: 12 * s),
    child: Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: lecturerCardShadowColor,
      shape: lecturerCardShape(large: true),
      child: InkWell(
        key: ValueKey('lecturer-portfolio-$index'),
        onTap: () => _openPortfolio(file),
        borderRadius: BorderRadius.circular(20 * s),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 16 * s),
          child: Row(
            children: [
              Container(
                width: 48 * s,
                height: 48 * s,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: homePink,
                  borderRadius: BorderRadius.circular(14 * s),
                ),
                child: _asset('candidate-file', 22, s, homeRed),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _copy(
                      file.filename,
                      s,
                      size: 13,
                      line: 20,
                      weight: FontWeight.w500,
                    ),
                    _gap(4, s),
                    _copy(file.title, s, size: 12, line: 18, color: homeMuted),
                  ],
                ),
              ),
              SizedBox(width: 8 * s),
              _asset('settings-chevronright', 20, s, homeMuted),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.candidate,
        s = math.min(MediaQuery.sizeOf(context).width / 390, 1.2),
        padding = MediaQuery.paddingOf(context);
    final files = p.userId != null
        ? const <LecturerPortfolioPreview>[]
        : lecturerPortfolioExamples[p.id] ?? const <LecturerPortfolioPreview>[];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                20 * s,
                padding.top + 20 * s,
                20 * s,
                8 * s,
              ),
              child: Column(
                children: [
                  const AuthenticatedBrandHeader(
                    role: AuthenticatedHeaderRole.lecturer,
                  ),
                  SizedBox(height: authenticatedHeaderContentGap * s),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali ke rekomendasi',
                        onPressed: () => _finish(),
                        style: IconButton.styleFrom(
                          backgroundColor: homeSurface,
                          minimumSize: Size(44 * s, 44 * s),
                        ),
                        icon: lecturerIcon('arrowleft', 20 * s, color: homeInk),
                      ),
                      SizedBox(width: 12 * s),
                      Expanded(
                        child: _copy(
                          'Detail mahasiswa',
                          s,
                          size: 20,
                          line: 27,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Container(
                        width: 44 * s,
                        height: 44 * s,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: homePink,
                          borderRadius: BorderRadius.circular(14 * s),
                        ),
                        child: lecturerIcon(
                          'userround',
                          24 * s,
                          color: homeRed,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                key: const ValueKey('lecturer-candidate-scroll'),
                padding: EdgeInsets.all(24 * s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24 * s),
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: temutimWarmRedGradient,
                              ),
                            ),
                          ),
                          const Positioned.fill(
                            child: CustomPaint(
                              painter: TemuTimWarmGradientArtwork(),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.all(16 * s),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 64 * s,
                                      height: 64 * s,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFFFE9E7),
                                        shape: BoxShape.circle,
                                      ),
                                      child: _copy(
                                        p.initials,
                                        s,
                                        size: 23,
                                        line: 30,
                                        color: temutimBurgundy,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(width: 14 * s),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _copy(
                                            p.name,
                                            s,
                                            size: 16,
                                            line: 22,
                                            color: Colors.white,
                                            weight: FontWeight.w700,
                                          ),
                                          _gap(3, s),
                                          _copy(
                                            p.program,
                                            s,
                                            size: 12,
                                            line: 18,
                                            color: Colors.white,
                                          ),
                                          _copy(
                                            p.userId == null
                                                ? '${p.university} · Mahasiswa S1 aktif · contoh'
                                                : '${p.university} · Mahasiswa',
                                            s,
                                            size: 12,
                                            line: 18,
                                            color: Colors.white,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                _gap(12, s),
                                Row(
                                  children: [
                                    lecturerIcon(
                                      'check',
                                      16 * s,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 8 * s),
                                    Expanded(
                                      child: _copy(
                                        'Bersedia berkolaborasi',
                                        s,
                                        size: 13,
                                        line: 20,
                                        color: Colors.white,
                                        weight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    _gap(24, s),
                    _heading('Skill & kompetensi', s),
                    _gap(12, s),
                    Wrap(
                      spacing: 8 * s,
                      runSpacing: 8 * s,
                      children: [
                        for (final skill in p.skillLabels)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 20 * s,
                              vertical: 7 * s,
                            ),
                            decoration: BoxDecoration(
                              color: homeSurface,
                              borderRadius: BorderRadius.circular(16 * s),
                            ),
                            child: _copy(skill, s, size: 12, line: 18),
                          ),
                      ],
                    ),
                    _gap(24, s),
                    _heading('Pengalaman relevan', s),
                    _gap(8, s),
                    _copy(p.experience, s, color: homeMuted),
                    _gap(24, s),
                    Container(
                      padding: EdgeInsets.all(16 * s),
                      decoration: BoxDecoration(
                        color: homeSurface,
                        borderRadius: BorderRadius.circular(22 * s),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _copy(
                            'Ketersediaan',
                            s,
                            size: 16,
                            line: 24,
                            weight: FontWeight.w600,
                          ),
                          _gap(12, s),
                          if (p.scientific) ...[
                            _copy(
                              'Karya ilmiah',
                              s,
                              size: 13,
                              line: 20,
                              color: homeRed,
                              weight: FontWeight.w500,
                            ),
                            _gap(4, s),
                            _copy(
                              '${p.scientificHours} jam tersedia per minggu',
                              s,
                            ),
                            _gap(12, s),
                          ],
                          if (p.community) ...[
                            _copy(
                              'Pengabdian',
                              s,
                              size: 13,
                              line: 20,
                              color: homeRed,
                              weight: FontWeight.w500,
                            ),
                            _gap(4, s),
                            _copy(
                              '${p.communityHours} jam tersedia per minggu',
                              s,
                            ),
                            _gap(12, s),
                          ],
                          _copy(
                            p.modes.join(' · '),
                            s,
                            size: 12,
                            line: 18,
                            color: homeMuted,
                          ),
                          _gap(8, s),
                          _copy(
                            '${_date(p.start)} – ${_date(p.end)}',
                            s,
                            size: 12,
                            line: 18,
                            color: homeMuted,
                          ),
                        ],
                      ),
                    ),
                    _gap(24, s),
                    Column(
                      key: _portfolio,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _heading('Portofolio', s),
                        _gap(12, s),
                        if (files.isEmpty)
                          _copy(
                            p.userId == null
                                ? 'Belum ada portofolio contoh untuk mahasiswa ini.'
                                : 'Mahasiswa belum membagikan file portofolio untuk kegiatan dosen.',
                            s,
                            color: homeMuted,
                          ),
                        for (final (i, file) in files.indexed)
                          _file(file, i, s),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 24 * s,
                vertical: 16 * s,
              ),
              child: SizedBox(
                width: double.infinity,
                child: _action(
                  widget.activity == null
                      ? 'Lihat portofolio'
                      : widget.invitationSession!.pendingFor(
                              widget.activity!.id,
                              p.id,
                            ) ==
                            null
                      ? 'Undang mahasiswa'
                      : 'Lihat status undangan',
                  widget.activity == null ? _seePortfolio : _invite,
                  s,
                  key: ValueKey(
                    widget.activity == null
                        ? 'lecturer-see-portfolio'
                        : 'lecturer-invite-student',
                  ),
                ),
              ),
            ),
            LecturerNavigation(
              selected: 'Beranda',
              onSelected: _finish,
              scale: s,
            ),
            SizedBox(height: math.max(34 * s, padding.bottom)),
          ],
        ),
      ),
    );
  }
}
