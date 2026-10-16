import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/student_profile.dart';
import '../models/competition_preview.dart';
import '../widgets/student_navigation.dart';
import 'competition_detail_page.dart';
import 'competition_explore_page.dart';
import '../services/team_repository.dart';
import 'my_teams_page.dart';
export '../models/competition_preview.dart' show HomeTeam;

class StudentHomePage extends StatefulWidget {
  const StudentHomePage({
    super.key,
    required this.profile,
    required this.onProfile,
    this.team,
    this.teams,
  });
  final StudentProfile profile;
  final VoidCallback onProfile;
  final HomeTeam? team;
  final TeamWorkspace? teams;
  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  final _scroll = ScrollController();
  final _competitionKey = GlobalKey(), _teamKey = GlobalKey();
  String _category = 'Semua', _tab = 'Beranda';
  bool _exploring = false, _showingTeams = false;
  @override
  void initState() {
    super.initState();
    widget.teams?.addListener(_teamChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.teams?.load();
    });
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
          ),
        ),
      );
    } finally {
      _exploring = false;
    }
    if (mounted && destination != null) _navigate(destination);
  }

  Future<void> _sheet(String title, List<Widget> children) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        builder: (sheetContext) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 22,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: homeInk,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...children,
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(color: homeRed),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
  void _invitations() => _sheet('Undangan', [
    const Text(
      'Undangan timmu akan muncul di sini.',
      style: TextStyle(fontFamily: 'Manrope', color: homeMuted, height: 1.6),
    ),
  ]);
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
          final top = math.max(44 * s, MediaQuery.viewPaddingOf(context).top);
          final bottom = math.max(
            34 * s,
            MediaQuery.viewPaddingOf(context).bottom,
          );
          final name = widget.profile.fullName.trim();
          final first = name.isEmpty ? '' : name.split(RegExp(r'\s+')).first;
          final items = competitionPreviews.where(
            (c) => _category == 'Semua' || c.category == _category,
          );
          return Column(
            children: [
              SizedBox(height: top),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24 * s),
                child: SizedBox(
                  height: 60 * s,
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/temutim/brand-mark.png',
                        width: 25 * s,
                        height: 25 * s,
                        color: homeRed,
                        excludeFromSemantics: true,
                      ),
                      SizedBox(width: 7 * s),
                      Text(
                        'TemuTim',
                        style: _text(
                          20,
                          28,
                          s,
                          weight: FontWeight.w600,
                        ).copyWith(letterSpacing: -.6 * s),
                      ),
                      const Spacer(),
                      _headerAction(
                        'Undangan',
                        const ValueKey('home-invitations'),
                        s,
                        _invitations,
                        Image.asset(
                          'assets/temutim/home-mail.png',
                          color: homeRed,
                          width: 21 * s,
                          height: 21 * s,
                          excludeFromSemantics: true,
                        ),
                        homeSurface,
                      ),
                      SizedBox(width: 12 * s),
                      _headerAction(
                        'Buka profil',
                        const ValueKey('home-avatar'),
                        s,
                        widget.onProfile,
                        Text(
                          name.isEmpty
                              ? '?'
                              : name.characters.first.toUpperCase(),
                          style: _text(16, 24, s, color: homeRed),
                        ),
                        homePink,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 4 * s),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('home-scroll'),
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(24 * s, 16 * s, 24 * s, 24 * s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _hero(first, s),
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
              ),
              SizedBox(height: bottom),
            ],
          );
        },
      ),
    ),
  );

  Widget _headerAction(
    String label,
    Key key,
    double s,
    VoidCallback onTap,
    Widget child,
    Color color,
  ) => Semantics(
    label: label,
    button: true,
    child: Material(
      color: color,
      shape: const CircleBorder(),
      child: InkWell(
        key: key,
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 44 * s,
          height: 44 * s,
          child: Center(child: child),
        ),
      ),
    ),
  );

  Widget _hero(String first, double s) => Container(
    key: const ValueKey('home-hero'),
    height: 176 * s,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24 * s),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF781D32), homeRed, Color(0xFFED8294)],
        stops: [0, .65, 1],
      ),
    ),
    child: Stack(
      children: [
        Positioned(
          left: 20 * s,
          top: 16 * s,
          width: 202 * s,
          child: Text(
            first.isEmpty ? 'Halo' : 'Halo, $first',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _text(
              13,
              20,
              s,
              color: Colors.white,
              weight: FontWeight.w500,
            ),
          ),
        ),
        Positioned(
          left: 20 * s,
          top: 42 * s,
          width: 202 * s,
          height: 60 * s,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topLeft,
            child: Text(
              'Temukan lomba.\nBangun timmu.',
              style: _text(
                24,
                30,
                s,
                color: Colors.white,
                weight: FontWeight.w600,
              ).copyWith(letterSpacing: -.5 * s),
            ),
          ),
        ),
        Positioned(
          left: 20 * s,
          top: 116 * s,
          width: 166 * s,
          height: 44 * s,
          child: MediaQuery.withNoTextScaling(
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22 * s),
              child: InkWell(
                onTap: () => _navigate('Lomba'),
                borderRadius: BorderRadius.circular(22 * s),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14 * s),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Jelajahi lomba',
                        style: _text(
                          13,
                          20,
                          s,
                          color: homeRed,
                          weight: FontWeight.w600,
                        ),
                      ),
                      studentIcon('arrowright', 16 * s, color: homeRed),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 222 * s,
          top: 64 * s,
          width: 104 * s,
          height: 104 * s,
          child: Image.asset(
            'assets/temutim/robot.png',
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ],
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20 * s),
        side: const BorderSide(color: homeBorder),
      ),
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
    padding: EdgeInsets.all(16 * s),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20 * s),
      border: Border.all(color: homeBorder),
    ),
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
            Text(item.deadline, style: _text(12, 18, s, color: homeMuted)),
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
  );
}
