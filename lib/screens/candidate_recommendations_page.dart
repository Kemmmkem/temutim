import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/candidate_preview.dart';
import '../models/team_need.dart';
import '../models/preview_invitations.dart';
import '../services/team_repository.dart';
import '../services/team_candidate_repository.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/student_navigation.dart';
import 'candidate_detail_page.dart';

enum RecommendationDestination {
  editNeeds(null),
  home('Beranda'),
  competitions('Lomba'),
  teams('Tim'),
  profile('Profil');

  const RecommendationDestination(this.tab);
  final String? tab;
  static RecommendationDestination? forTab(String tab) =>
      values.where((value) => value.tab == tab).firstOrNull;
}

class CandidateRecommendationsPage extends StatefulWidget {
  const CandidateRecommendationsPage({
    super.key,
    required this.need,
    this.invitationSession,
    this.teams,
    this.liveCandidates = false,
  });
  final TeamNeed need;
  final InvitationPreviewSession? invitationSession;
  final TeamWorkspace? teams;
  final bool liveCandidates;
  @override
  State<CandidateRecommendationsPage> createState() =>
      _CandidateRecommendationsPageState();
}

class _CandidateRecommendationsPageState
    extends State<CandidateRecommendationsPage> {
  final _scroll = ScrollController();
  String _filter = 'Semua';
  int _selectedMember = 1;
  bool _openingProfile = false;
  bool _loadingCandidates = true;
  String? _candidateError;
  List<CandidatePreview> _candidates = const [];
  late final _invitations =
      widget.invitationSession ?? InvitationPreviewSession();
  @override
  void initState() {
    super.initState();
    if (widget.liveCandidates) {
      _loadCandidates();
    } else {
      _candidates = candidateExamples[widget.need.competitionId] ?? const [];
      _loadingCandidates = false;
    }
  }

  Future<void> _loadCandidates() async {
    setState(() {
      _loadingCandidates = true;
      _candidateError = null;
    });
    try {
      final candidates = await TeamCandidateRepository(
        client: Supabase.instance.client,
      ).load(widget.need.competitionId);
      if (!mounted) return;
      setState(() {
        _candidates = candidates;
        _loadingCandidates = false;
      });
    } on TeamCandidateProblem catch (error) {
      if (!mounted) return;
      setState(() {
        _candidateError = error.message;
        _loadingCandidates = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _candidateError = 'Pencarian profil belum tersedia. Coba lagi.';
        _loadingCandidates = false;
      });
    }
  }

  TeamNeed get _activeNeed => widget.need.forMember(_selectedMember);

  Set<String> get _requiredSkills => _activeNeed.skills.toSet();

  List<CandidatePreview> get _shown =>
      (_candidates
          .where((candidate) => candidate.isVisibleRecommendation(_activeNeed))
          .where(
            (candidate) => switch (_filter) {
              'Skill relevan' => candidate.relevantTo(_requiredSkills),
              'Pengalaman tercatat' => candidate.hasCompetitionExperience,
              _ => true,
            },
          )
          .toList()
        ..sort(
          (a, b) =>
              b.matchScore(_activeNeed).compareTo(a.matchScore(_activeNeed)),
        ));
  @override
  void dispose() {
    _scroll.dispose();
    if (widget.invitationSession == null) _invitations.dispose();
    super.dispose();
  }

  TextStyle _text(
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
  Widget _asset(String name, double size, {Color color = homeInk}) =>
      Image.asset(
        'assets/temutim/$name.png',
        width: size,
        height: size,
        color: color,
        excludeFromSemantics: true,
      );
  void _select(String filter) {
    if (_filter == filter) return;
    setState(() => _filter = filter);
  }

  void _selectMember(int member) {
    if (_selectedMember == member) return;
    setState(() => _selectedMember = member);
  }

  Widget _chips(CandidatePreview candidate, double s) => Wrap(
    spacing: 8 * s,
    runSpacing: 8 * s,
    children: [
      for (var i = 0; i < candidate.skills.length; i++)
        Container(
          constraints: BoxConstraints(
            minWidth: candidate.skillWidths[i] * s,
            minHeight: 28 * s,
          ),
          padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 5 * s),
          decoration: BoxDecoration(
            color: homePink,
            borderRadius: BorderRadius.circular(14 * s),
          ),
          child: Text(
            candidate.skills[i],
            textAlign: TextAlign.center,
            style: _text(12, 18, s, color: homeRed, weight: FontWeight.w500),
          ),
        ),
    ],
  );
  Future<void> _profile(CandidatePreview candidate, double s) async {
    if (_openingProfile) return;
    _openingProfile = true;
    try {
      final tab = await Navigator.push<String>(
        context,
        MaterialPageRoute<String>(
          builder: (_) => CandidateDetailPage(
            candidate: candidate.withMatch(_activeNeed),
            need: _activeNeed,
            invitationSession: _invitations,
            teams: widget.teams,
          ),
        ),
      );
      if (mounted && tab != null) {
        final destination = RecommendationDestination.forTab(tab);
        if (destination != null) Navigator.pop(context, destination);
      }
    } finally {
      _openingProfile = false;
    }
  }

  Widget _candidate(CandidatePreview candidate, double s) => Container(
    key: ValueKey('candidate-${candidate.id}'),
    padding: EdgeInsets.all(16 * s),
    decoration: homeCardDecoration(large: true),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: 48 * s),
          child: Row(
            children: [
              Container(
                width: 40 * s,
                constraints: BoxConstraints(minHeight: 40 * s),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: homeSurface,
                  borderRadius: BorderRadius.circular(14 * s),
                ),
                child: Text(
                  candidate.initials,
                  style: _text(13, 20, s, weight: FontWeight.w600),
                ),
              ),
              SizedBox(width: 10 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      candidate.name,
                      style: _text(16, 24, s, weight: FontWeight.w600),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      candidate.programme,
                      style: _text(12, 18, s, color: homeMuted),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10 * s),
              SizedBox(
                width: 84 * s,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${candidate.matchScore(_activeNeed)}/100',
                      textAlign: TextAlign.right,
                      style: _text(
                        18,
                        24,
                        s,
                        color: homeRed,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'cakupan kebutuhan',
                      textAlign: TextAlign.right,
                      style: _text(12, 18, s, color: homeMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12 * s),
        _chips(candidate, s),
        SizedBox(height: 12 * s),
        Text(
          'Alasan rekomendasi',
          style: _text(13, 20, s, weight: FontWeight.w600),
        ),
        SizedBox(height: 6 * s),
        Text(candidate.matchReason(_activeNeed), style: _text(14, 22, s)),
        if (candidate.missingSkills(_activeNeed).isNotEmpty) ...[
          SizedBox(height: 8 * s),
          Text(
            'Belum tercantum di profil kandidat',
            style: _text(12, 18, s, color: homeMuted, weight: FontWeight.w600),
          ),
          SizedBox(height: 4 * s),
          Text(
            candidate.missingSkills(_activeNeed).join(' · '),
            style: _text(12, 18, s, color: homeRed),
          ),
        ],
        SizedBox(height: 12 * s),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _asset('recommendation-book', 16 * s, color: homeMuted),
            SizedBox(width: 8 * s),
            Expanded(
              child: Text(
                candidate.experience,
                style: _text(12, 18, s, color: homeMuted),
              ),
            ),
          ],
        ),
        SizedBox(height: 12 * s),
        TextButton(
          key: ValueKey('candidate-profile-${candidate.id}'),
          onPressed: () => _profile(candidate, s),
          style: TextButton.styleFrom(
            backgroundColor: homePink,
            foregroundColor: homeRed,
            minimumSize: Size.fromHeight(44 * s),
            padding: EdgeInsets.symmetric(vertical: 12 * s),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22 * s),
            ),
          ),
          child: Text(
            'Lihat profil',
            style: _text(13, 20, s, color: homeRed, weight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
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
          final shown = _shown;
          return Column(
            children: [
              SizedBox(
                height: math.max(44 * s, MediaQuery.viewPaddingOf(context).top),
              ),
              Container(
                constraints: BoxConstraints(minHeight: 64 * s),
                padding: EdgeInsets.symmetric(horizontal: 16 * s),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali ke kebutuhan tim',
                      constraints: BoxConstraints.tightFor(
                        width: 44 * s,
                        height: 44 * s,
                      ),
                      padding: EdgeInsets.zero,
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => Navigator.maybePop(context),
                      icon: _asset('detail-back', 20 * s),
                    ),
                    SizedBox(width: 8 * s),
                    Expanded(
                      child: Text(
                        'Rekomendasi anggota',
                        style: _text(16, 24, s, weight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('recommendations-scroll'),
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(24 * s, 8 * s, 24 * s, 24 * s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Temukan rekan tim.',
                        style: _text(
                          28,
                          36,
                          s,
                          weight: FontWeight.w700,
                        ).copyWith(fontFamily: 'Inter'),
                      ),
                      SizedBox(height: 8 * s),
                      Text(
                        'Bandingkan skill dan pengalaman.',
                        style: _text(14, 22, s, color: homeMuted),
                      ),
                      SizedBox(height: 20 * s),
                      Container(
                        constraints: BoxConstraints(minHeight: 100 * s),
                        padding: EdgeInsets.all(16 * s),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20 * s),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF781D32),
                              homeRed,
                              Color(0xFFED8294),
                            ],
                            stops: [0, .65, 1],
                          ),
                        ),
                        child: Row(
                          children: [
                            studentIcon('trophy', 24 * s, color: Colors.white),
                            SizedBox(width: 12 * s),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.need.competition.name,
                                    style: _text(
                                      16,
                                      24,
                                      s,
                                      color: Colors.white,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(height: 6 * s),
                                  Text(
                                    'Kebutuhan Anggota $_selectedMember\n${_activeNeed.skills.join(' · ')}',
                                    style: _text(
                                      12,
                                      18,
                                      s,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 16 * s),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (
                              var member = 1;
                              member <= widget.need.additionalMembers;
                              member++
                            ) ...[
                              if (member > 1) SizedBox(width: 8 * s),
                              Semantics(
                                selected: _selectedMember == member,
                                button: true,
                                child: Material(
                                  color: _selectedMember == member
                                      ? homeRed
                                      : homePink,
                                  borderRadius: BorderRadius.circular(18 * s),
                                  child: InkWell(
                                    key: ValueKey(
                                      'recommendation-member-$member',
                                    ),
                                    onTap: () => _selectMember(member),
                                    borderRadius: BorderRadius.circular(18 * s),
                                    child: Container(
                                      constraints: BoxConstraints(
                                        minHeight: 36 * s,
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16 * s,
                                        vertical: 9 * s,
                                      ),
                                      child: Text(
                                        'Anggota $member',
                                        style: _text(
                                          12,
                                          18,
                                          s,
                                          color: _selectedMember == member
                                              ? Colors.white
                                              : homeRed,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: 12 * s),
                      Text(
                        widget.liveCandidates
                            ? 'Profil mahasiswa tersimpan · diurutkan menurut kecocokan skill, bukan hasil AI.'
                            : 'Data kandidat contoh · diurutkan menurut kecocokan skill, bukan hasil AI.',
                        style: _text(12, 18, s, color: homeMuted),
                      ),
                      SizedBox(height: 16 * s),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final filter in [
                              ('Semua', 62.0),
                              ('Skill relevan', 104.0),
                              ('Pengalaman tercatat', 154.0),
                            ]) ...[
                              if (filter.$1 != 'Semua') SizedBox(width: 8 * s),
                              Semantics(
                                selected: _filter == filter.$1,
                                button: true,
                                child: Material(
                                  color: _filter == filter.$1
                                      ? homeRed
                                      : homeSurface,
                                  borderRadius: BorderRadius.circular(18 * s),
                                  child: InkWell(
                                    key: ValueKey(
                                      'candidate-filter-${filter.$1}',
                                    ),
                                    onTap: () => _select(filter.$1),
                                    borderRadius: BorderRadius.circular(18 * s),
                                    child: Container(
                                      constraints: BoxConstraints(
                                        minWidth: filter.$2 * s,
                                        minHeight: 36 * s,
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12 * s,
                                        vertical: 9 * s,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        filter.$1,
                                        style: _text(
                                          12,
                                          18,
                                          s,
                                          color: _filter == filter.$1
                                              ? Colors.white
                                              : homeMuted,
                                          weight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: 16 * s),
                      if (_loadingCandidates)
                        Container(
                          key: const ValueKey('candidate-loading'),
                          padding: EdgeInsets.all(24 * s),
                          decoration: BoxDecoration(
                            color: homeSurface,
                            borderRadius: BorderRadius.circular(20 * s),
                          ),
                          child: Column(
                            children: [
                              SizedBox(
                                width: 24 * s,
                                height: 24 * s,
                                child: const CircularProgressIndicator(),
                              ),
                              SizedBox(height: 12 * s),
                              Text(
                                'Memuat profil mahasiswa…',
                                style: _text(13, 20, s, color: homeMuted),
                              ),
                            ],
                          ),
                        )
                      else if (_candidateError != null)
                        Container(
                          key: const ValueKey('candidate-error'),
                          padding: EdgeInsets.all(20 * s),
                          decoration: BoxDecoration(
                            color: homeSurface,
                            borderRadius: BorderRadius.circular(20 * s),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Belum bisa memuat profil mahasiswa.',
                                style: _text(
                                  16,
                                  24,
                                  s,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 8 * s),
                              Text(
                                _candidateError!,
                                style: _text(14, 22, s, color: homeMuted),
                              ),
                              TextButton(
                                onPressed: _loadCandidates,
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        )
                      else if (shown.isEmpty)
                        Container(
                          key: const ValueKey('candidate-empty'),
                          padding: EdgeInsets.all(20 * s),
                          decoration: BoxDecoration(
                            color: homeSurface,
                            borderRadius: BorderRadius.circular(20 * s),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Belum ada kandidat relevan untuk Anggota $_selectedMember.',
                                style: _text(
                                  16,
                                  24,
                                  s,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 8 * s),
                              Text(
                                'Kandidat akan muncul setelah mahasiswa lain menyimpan profil. Pastikan skill Anggota $_selectedMember sudah sesuai.',
                                style: _text(14, 22, s, color: homeMuted),
                              ),
                              TextButton(
                                onPressed: widget.liveCandidates
                                    ? _loadCandidates
                                    : () => _select('Semua'),
                                child: Text(
                                  widget.liveCandidates
                                      ? 'Muat ulang profil'
                                      : 'Tampilkan semua contoh',
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        for (var i = 0; i < shown.length; i++) ...[
                          if (i > 0) SizedBox(height: 16 * s),
                          _candidate(shown[i], s),
                        ],
                      SizedBox(height: 20 * s),
                      Text(
                        'Persentase menunjukkan kecocokan skill untuk Anggota $_selectedMember. Ini bukan prediksi peluang menang.',
                        style: _text(12, 18, s, color: homeMuted),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: homeBorder)),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: 24 * s,
                  vertical: 13 * s,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    key: const ValueKey('recommendations-edit'),
                    onPressed: () => Navigator.pop(
                      context,
                      RecommendationDestination.editNeeds,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: homeRed,
                      side: const BorderSide(color: homeRed),
                      minimumSize: Size.fromHeight(50 * s),
                      padding: EdgeInsets.symmetric(vertical: 13 * s),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25 * s),
                      ),
                    ),
                    child: Text(
                      'Ubah kebutuhan',
                      style: _text(
                        16,
                        24,
                        s,
                        color: homeRed,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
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
