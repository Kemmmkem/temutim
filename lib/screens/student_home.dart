import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/student_profile.dart';
import '../models/competition_preview.dart';
import '../models/competition.dart';
import '../widgets/student_navigation.dart';
import 'competition_detail_page.dart';
import 'competition_explore_page.dart';
import '../services/team_repository.dart';
import '../services/competition_repository.dart';
import '../widgets/competition_poster_image.dart';
import '../widgets/temutim_design_system.dart';
import '../widgets/authenticated_brand_header.dart';
import 'my_teams_page.dart';
import '../services/team_invitation_store.dart';
export '../models/competition_preview.dart' show HomeTeam;

class StudentHomePage extends StatefulWidget {
  const StudentHomePage({
    super.key,
    required this.profile,
    required this.onProfile,
    this.onInvitations,
    this.invitationCount = 0,
    this.onFacultyAvailability,
    this.team,
    this.teams,
    this.competitionRepository,
    this.teamStore,
  });
  final StudentProfile profile;
  final VoidCallback onProfile;
  final VoidCallback? onInvitations;
  final int invitationCount;
  final VoidCallback? onFacultyAvailability;
  final HomeTeam? team;
  final TeamWorkspace? teams;
  final CompetitionRepository? competitionRepository;
  final TeamInvitationStore? teamStore;
  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  final _scroll = ScrollController();
  final _competitionKey = GlobalKey(), _teamKey = GlobalKey();
  String _category = 'Semua', _tab = 'Beranda';
  bool _exploring = false, _showingTeams = false;
  List<CompetitionPreview> _published = const [];
  StreamSubscription<List<Competition>>? _competitionSubscription;
  bool _competitionLoading = false;
  String? _competitionError;
  @override
  void initState() {
    super.initState();
    widget.teams?.addListener(_teamChanged);
    _listenToCompetitions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.teams?.load();
    });
  }

  void _listenToCompetitions() {
    final repository = widget.competitionRepository;
    if (repository == null) return;
    _competitionLoading = true;
    _competitionSubscription = repository.watchPublished().listen(
      (values) {
        if (!mounted) return;
        setState(() {
          _published = values.map(CompetitionPreview.fromCompetition).toList();
          _competitionLoading = false;
          _competitionError = null;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() {
          _competitionLoading = false;
          _competitionError = 'Informasi lomba belum dapat dimuat.';
        });
      },
    );
  }

  void _teamChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant StudentHomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teams != widget.teams) {
      oldWidget.teams?.removeListener(_teamChanged);
      widget.teams?.addListener(_teamChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.teams?.load();
      });
    }
  }

  Future<void> _showTeams() async {
    if (_showingTeams) return;
    _showingTeams = true;
    try {
      final destination = await Navigator.push<String>(
        context,
        MaterialPageRoute<String>(
          builder: (_) => MyTeamsPage(
            teams: widget.teams,
            ownerName: widget.profile.fullName,
            teamStore: widget.teamStore,
          ),
        ),
      );
      if (mounted && destination != null) _navigate(destination);
    } finally {
      _showingTeams = false;
    }
  }

  @override
  void dispose() {
    widget.teams?.removeListener(_teamChanged);
    _competitionSubscription?.cancel();
    _scroll.dispose();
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
  void _scrollTo(GlobalKey key) {
    final target = key.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        alignment: 0,
      );
    }
  }

  void _navigate(String tab) {
    if (tab == 'Undangan') {
      widget.onInvitations?.call();
      return;
    }
    if (tab == 'Lomba') {
      _explore();
      return;
    }
    if (tab == 'Tim') {
      _showTeams();
      return;
    }
    if (tab == 'Profil') {
      widget.onProfile();
      return;
    }
    setState(() => _tab = tab);
    if (tab == 'Beranda') {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
    if (tab == 'Tim') _scrollTo(_teamKey);
  }

  Future<void> _explore() async {
    if (_exploring) return;
    _exploring = true;
    String? destination;
    try {
      destination = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          builder: (_) => CompetitionExplorePage(
            teams: widget.teams,
            ownerName: widget.profile.fullName,
            repository: widget.competitionRepository,
          ),
        ),
      );
    } finally {
      _exploring = false;
    }
    if (mounted && destination != null) _navigate(destination);
  }

  Future<void> _detail(CompetitionPreview item) async {
    final destination = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) =>
            CompetitionDetailPage(competition: item, teams: widget.teams),
      ),
    );
    if (mounted && destination != null) _navigate(destination);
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
          final top = MediaQuery.viewPaddingOf(context).top + 32;
          final bottom = math.max(
            34 * s,
            MediaQuery.viewPaddingOf(context).bottom,
          );
          final name = widget.profile.fullName.trim();
          final source = widget.competitionRepository == null
              ? competitionPreviews
              : _published;
          final items = source.where(
            (c) => _category == 'Semua' || c.category == _category,
          );
          return Column(
            children: [
              SizedBox(height: top),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AuthenticatedBrandHeader(
                  role: AuthenticatedHeaderRole.student,
                  trailing: Semantics(
                    label: 'Buka profil mahasiswa',
                    button: true,
                    child: Material(
                      color: homePink,
                      shape: const CircleBorder(),
                      child: InkWell(
                        key: const ValueKey('home-avatar'),
                        onTap: widget.onProfile,
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 40 * s,
                          height: 40 * s,
                          child: Center(
                            child: Text(
                              name.isEmpty
                                  ? '?'
                                  : name.characters.first.toUpperCase(),
                              style: _text(16, 24, s, color: homeRed),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: authenticatedHeaderContentGap),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('home-scroll'),
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(20 * s, 0, 20 * s, 24 * s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _hero(s),
                      if (widget.onFacultyAvailability != null) ...[
                        SizedBox(height: 12 * s),
                        _facultyCollaborationCard(s),
                      ],
                      SizedBox(height: 16 * s),
                      _teamCard(s),
                      SizedBox(height: 24 * s),
                      Column(
                        key: _competitionKey,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Lomba pilihan',
                                  style: _text(
                                    18,
                                    24,
                                    s,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                'Untukmu',
                                style: _text(12, 18, s, color: homeMuted),
                              ),
                            ],
                          ),
                          SizedBox(height: 12 * s),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final category in [
                                  'Semua',
                                  'Bisnis',
                                  'Teknologi',
                                  'Karya ilmiah',
                                ]) ...[
                                  if (category != 'Semua')
                                    SizedBox(width: 8 * s),
                                  Semantics(
                                    selected: _category == category,
                                    button: true,
                                    child: Material(
                                      color: _category == category
                                          ? homeRed
                                          : homeSurface,
                                      borderRadius: BorderRadius.circular(
                                        22 * s,
                                      ),
                                      child: InkWell(
                                        key: ValueKey('home-filter-$category'),
                                        borderRadius: BorderRadius.circular(
                                          22 * s,
                                        ),
                                        onTap: () => setState(
                                          () => _category = category,
                                        ),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minWidth:
                                                (switch (category) {
                                                  'Semua' => 60.0,
                                                  'Bisnis' => 70.0,
                                                  'Teknologi' => 88.0,
                                                  _ => 100.0,
                                                }) *
                                                s,
                                          ),
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 10 * s,
                                              vertical: 10 * s,
                                            ),
                                            child: Text(
                                              category,
                                              textAlign: TextAlign.center,
                                              style: _text(
                                                12,
                                                16,
                                                s,
                                                color: _category == category
                                                    ? Colors.white
                                                    : homeMuted,
                                                weight: FontWeight.w500,
                                              ),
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
                          if (_competitionLoading)
                            const LinearProgressIndicator(minHeight: 2),
                          if (_competitionError != null) ...[
                            Text(
                              _competitionError!,
                              style: _text(12, 18, s, color: homeRed),
                            ),
                            SizedBox(height: 12 * s),
                          ],
                          if (!_competitionLoading &&
                              _competitionError == null &&
                              items.isEmpty)
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 16 * s),
                              child: Text(
                                'Belum ada lomba aktif untuk kategori ini.',
                                style: _text(12, 18, s, color: homeMuted),
                              ),
                            ),
                          for (final item in items) ...[
                            _competition(item, s),
                            SizedBox(height: 12 * s),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              StudentNavigation(
                selected: _tab,
                onSelected: _navigate,
                scale: s,
                invitationCount: widget.invitationCount,
              ),
              SizedBox(height: bottom),
            ],
          );
        },
      ),
    ),
  );

  Widget _hero(double s) => Container(
    key: const ValueKey('home-hero'),
    height: 112 * s,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20 * s),
      gradient: temutimWarmRedGradient,
    ),
    child: Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: TemuTimWarmGradientArtwork()),
          ),
        ),
        Positioned(
          left: 16 * s,
          top: 16 * s,
          width: 222 * s,
          child: Text(
            'Mulai dari lombanya.',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _text(
              17,
              23,
              s,
              color: Colors.white,
              weight: FontWeight.w700,
            ).copyWith(letterSpacing: -.25 * s),
          ),
        ),
        Positioned(
          left: 16 * s,
          top: 46 * s,
          width: 224 * s,
          child: Text(
            'Pilih tantangan, lalu cari anggota untuk melengkapi tim.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _text(11, 16, s, color: Colors.white.withValues(alpha: .94)),
          ),
        ),
        Positioned(
          right: 7 * s,
          top: 7 * s,
          width: 92 * s,
          height: 98 * s,
          child: Image.asset(
            'assets/temutim/robot-celebration.png',
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
        Positioned.fill(
          child: Semantics(
            button: true,
            label: 'Mulai mencari lomba',
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => _navigate('Lomba'),
                borderRadius: BorderRadius.circular(20 * s),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _facultyCollaborationCard(double s) => Semantics(
    button: true,
    label: 'Atur kesiapan kolaborasi dengan dosen',
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: temutimCardBorderColor),
        borderRadius: BorderRadius.circular(18 * s),
      ),
      child: InkWell(
        key: const ValueKey('home-faculty-availability'),
        onTap: widget.onFacultyAvailability,
        borderRadius: BorderRadius.circular(18 * s),
        child: Padding(
          padding: EdgeInsets.all(14 * s),
          child: Row(
            children: [
              Container(
                width: 46 * s,
                height: 46 * s,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: homePink,
                  borderRadius: BorderRadius.circular(14 * s),
                ),
                child: Icon(
                  Icons.handshake_outlined,
                  color: homeRed,
                  size: 23 * s,
                ),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kolaborasi dengan dosen',
                      style: _text(14, 20, s, weight: FontWeight.w700),
                    ),
                    SizedBox(height: 3 * s),
                    Text(
                      'Bersedia terlibat? Atur skill dan waktu luangmu.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _text(11, 17, s, color: homeMuted),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8 * s),
              Container(
                width: 32 * s,
                height: 32 * s,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: homePink,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: homeRed,
                  size: 18 * s,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _teamCard(double s) {
    final saved = widget.teams?.items.firstOrNull;
    final team =
        widget.team ??
        (saved == null
            ? null
            : HomeTeam(
                name: saved.name,
                memberCount: 1,
                status: 'Masih membutuhkan ${saved.additionalMembers} anggota.',
              ));
    return Material(
      key: _teamKey,
      color: Colors.white,
      elevation: 1,
      shadowColor: temutimCardShadowColor,
      shape: homeCardShape(large: true),
      child: InkWell(
        onTap: () => _navigate(team != null ? 'Tim' : 'Lomba'),
        borderRadius: BorderRadius.circular(20 * s),
        child: Container(
          constraints: BoxConstraints(minHeight: 88 * s),
          padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 12 * s),
          child: Row(
            children: [
              Container(
                width: 40 * s,
                height: 40 * s,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: homeSurface,
                  borderRadius: BorderRadius.circular(14 * s),
                ),
                child: studentIcon('users', 20 * s),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team?.name ??
                          (widget.teams != null && !widget.teams!.loaded
                              ? 'Tim kamu'
                              : 'Belum ada tim'),
                      style: _text(16, 24, s, weight: FontWeight.w600),
                    ),
                    SizedBox(height: 2 * s),
                    if (team != null)
                      Text(
                        '${team.memberCount} anggota',
                        style: _text(12, 18, s, color: homeMuted),
                      ),
                    Text(
                      team?.status ??
                          (widget.teams != null && !widget.teams!.loaded
                              ? 'Buka tab Tim untuk memuat kebutuhanmu.'
                              : 'Pilih lomba untuk mulai\nmembentuk tim.'),
                      style: _text(12, 18, s, color: homeMuted),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8 * s),
              studentIcon('arrowright', 20 * s, color: homeRed),
            ],
          ),
        ),
      ),
    );
  }

  Widget _competition(CompetitionPreview item, double s) => Container(
    key: ValueKey('home-card-${item.id}'),
    constraints: BoxConstraints(minHeight: 188 * s),
    clipBehavior: Clip.antiAlias,
    decoration: homeCardDecoration(large: true),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (item.posterUrl != null) ...[
          CompetitionPosterImage(
            path: item.posterUrl,
            height: 190 * s,
            radius: 0,
          ),
        ],
        Padding(
          padding: EdgeInsets.all(16 * s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14 * s,
                      vertical: 4 * s,
                    ),
                    decoration: BoxDecoration(
                      color: homePink,
                      borderRadius: BorderRadius.circular(20 * s),
                    ),
                    child: Text(
                      item.type,
                      style: _text(
                        12,
                        16,
                        s,
                        color: homeRed,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    item.deadline,
                    style: _text(12, 18, s, color: homeMuted),
                  ),
                ],
              ),
              SizedBox(height: 8 * s),
              Text(item.name, style: _text(16, 24, s, weight: FontWeight.w600)),
              SizedBox(height: 6 * s),
              Row(
                children: [
                  studentIcon('users', 16 * s, color: homeMuted),
                  SizedBox(width: 6 * s),
                  Expanded(
                    child: Text(
                      item.members,
                      style: _text(12, 18, s, color: homeMuted),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6 * s),
              Text(
                'Skill relevan: ${item.skills}',
                style: _text(12, 18, s, color: homeMuted),
              ),
              SizedBox(height: 8 * s),
              InkWell(
                key: ValueKey('home-detail-${item.id}'),
                onTap: () => _detail(item),
                borderRadius: BorderRadius.circular(8 * s),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: 44 * s),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Detail lomba',
                        style: _text(
                          13,
                          20,
                          s,
                          color: homeRed,
                          weight: FontWeight.w600,
                        ),
                      ),
                      studentIcon('arrowright', 18 * s, color: homeRed),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
