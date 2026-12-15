import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/competition_preview.dart';
import '../models/competition.dart';
import '../models/competition_detail_data.dart';
import '../widgets/student_navigation.dart';
import 'competition_detail_page.dart';
import 'my_teams_page.dart';
import '../services/team_repository.dart';
import '../widgets/competition_poster_image.dart';
import '../services/competition_repository.dart';
import '../services/team_invitation_store.dart';
import '../widgets/authenticated_brand_header.dart';
import '../widgets/temutim_design_system.dart';

class CompetitionExplorePage extends StatefulWidget {
  const CompetitionExplorePage({
    super.key,
    this.teams,
    this.ownerName = '',
    this.repository,
    this.teamStore,
  });
  final String ownerName;
  final TeamWorkspace? teams;
  final CompetitionRepository? repository;
  final TeamInvitationStore? teamStore;
  @override
  State<CompetitionExplorePage> createState() => _CompetitionExplorePageState();
}

class _CompetitionExplorePageState extends State<CompetitionExplorePage> {
  final _search = TextEditingController(), _scroll = ScrollController();
  String _category = 'Semua';
  bool _openingDetail = false, _openingTeams = false;
  List<CompetitionPreview> _published = const [];
  StreamSubscription<List<Competition>>? _subscription;
  bool _loading = false;
  String? _error;
  String get _query =>
      _search.text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  List<CompetitionPreview> get _results =>
      (widget.repository == null ? competitionPreviews : _published)
          .where(
            (item) =>
                (_category == 'Semua' || item.type == _category) &&
                item.name.toLowerCase().contains(_query),
          )
          .toList();
  @override
  void initState() {
    super.initState();
    final repository = widget.repository;
    if (repository != null) {
      _loading = true;
      _subscription = repository.watchPublished().listen(
        (values) {
          if (!mounted) return;
          setState(() {
            _published = values
                .map(CompetitionPreview.fromCompetition)
                .toList();
            _loading = false;
            _error = null;
          });
        },
        onError: (_) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = 'Informasi lomba belum dapat dimuat.';
          });
        },
      );
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _search.dispose();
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
  Widget _asset(String name, double size, {Color color = homeMuted}) =>
      Image.asset(
        'assets/temutim/$name.png',
        width: size,
        height: size,
        color: color,
        excludeFromSemantics: true,
      );
  void _changed() {
    setState(() {});
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _filter(String category) {
    FocusScope.of(context).unfocus();
    _category = category;
    _changed();
  }

  void _navigate(String tab) {
    if (tab == 'Lomba') return;
    if (tab == 'Tim') {
      _showTeams();
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(tab);
  }

  Future<void> _showTeams() async {
    if (_openingTeams) return;
    _openingTeams = true;
    FocusScope.of(context).unfocus();
    try {
      final destination = await Navigator.push<String>(
        context,
        MaterialPageRoute<String>(
          builder: (_) => MyTeamsPage(
            teams: widget.teams,
            ownerName: widget.ownerName,
            teamStore: widget.teamStore,
          ),
        ),
      );
      if (mounted &&
          destination != null &&
          destination != 'Lomba' &&
          destination != 'Tim') {
        _navigate(destination);
      }
    } finally {
      _openingTeams = false;
    }
  }

  void _reset() {
    _search.clear();
    _category = 'Semua';
    FocusScope.of(context).unfocus();
    _changed();
  }

  Future<void> _detail(CompetitionPreview item) async {
    if (_openingDetail) return;
    _openingDetail = true;
    FocusScope.of(context).unfocus();
    try {
      final destination = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          builder: (_) =>
              CompetitionDetailPage(competition: item, teams: widget.teams),
        ),
      );
      if (mounted && destination != null && destination != 'Lomba') {
        _navigate(destination);
      }
    } finally {
      _openingDetail = false;
    }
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
          final s = constraints.maxWidth / 390, results = _results;
          final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
          final top = MediaQuery.viewPaddingOf(context).top + 32;
          final bottom = keyboard
              ? 0.0
              : math.max(34 * s, MediaQuery.viewPaddingOf(context).bottom);
          return Column(
            children: [
              SizedBox(height: top),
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
                      Tooltip(
                        message: 'Kembali',
                        child: Semantics(
                          label: 'Kembali',
                          button: true,
                          child: InkWell(
                            key: const ValueKey('explore-back'),
                            borderRadius: BorderRadius.circular(22 * s),
                            onTap: () => Navigator.of(context).pop(),
                            child: SizedBox(
                              width: 44 * s,
                              height: 44 * s,
                              child: Center(
                                child: _asset(
                                  'detail-back',
                                  20 * s,
                                  color: homeInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8 * s),
                      Expanded(
                        child: Text(
                          'Jelajahi lomba',
                          style: _text(18, 24, s, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 8 * s),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24 * s),
                child: Container(
                  constraints: BoxConstraints(minHeight: 50 * s),
                  padding: EdgeInsets.only(left: 16 * s, right: 6 * s),
                  decoration: BoxDecoration(
                    color: homeSurface,
                    borderRadius: BorderRadius.circular(25 * s),
                    border: Border.all(color: homeBorder),
                  ),
                  child: Row(
                    children: [
                      _asset('explore-search', 20 * s),
                      SizedBox(width: 12 * s),
                      Expanded(
                        child: TextField(
                          key: const ValueKey('explore-search-field'),
                          controller: _search,
                          textInputAction: TextInputAction.search,
                          style: _text(14, 22, s),
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(120),
                          ],
                          onChanged: (_) => _changed(),
                          onSubmitted: (_) => FocusScope.of(context).unfocus(),
                          decoration: InputDecoration(
                            hintText: 'Cari nama lomba',
                            hintStyle: _text(14, 22, s, color: homeMuted),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              vertical: 13 * s,
                            ),
                          ),
                        ),
                      ),
                      if (_search.text.isNotEmpty)
                        Tooltip(
                          message: 'Hapus pencarian',
                          child: InkWell(
                            key: const ValueKey('explore-clear'),
                            borderRadius: BorderRadius.circular(22 * s),
                            onTap: () {
                              _search.clear();
                              _changed();
                            },
                            child: SizedBox(
                              width: 44 * s,
                              height: 44 * s,
                              child: Center(
                                child: _asset('detail-close', 18 * s),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 14 * s),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24 * s),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final category in [
                        'Semua',
                        'Business case',
                        'Hackathon',
                        'Karya ilmiah',
                      ]) ...[
                        if (category != 'Semua') SizedBox(width: 6 * s),
                        Semantics(
                          button: true,
                          selected: _category == category,
                          child: Material(
                            color: _category == category
                                ? homeRed
                                : homeSurface,
                            borderRadius: BorderRadius.circular(22 * s),
                            child: InkWell(
                              key: ValueKey('explore-filter-$category'),
                              onTap: () => _filter(category),
                              borderRadius: BorderRadius.circular(22 * s),
                              child: Container(
                                constraints: BoxConstraints(minHeight: 44 * s),
                                width:
                                    (switch (category) {
                                      'Semua' => 54.0,
                                      'Business case' => 94.0,
                                      'Hackathon' => 80.0,
                                      _ => 96.0,
                                    }) *
                                    s *
                                    math.max(
                                      1.0,
                                      MediaQuery.textScalerOf(context)
                                              .scale(12) /
                                          12,
                                    ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 6 * s,
                                  vertical: 13 * s,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    category,
                                    maxLines: 1,
                                    softWrap: false,
                                    textAlign: TextAlign.center,
                                    style: _text(
                                      12,
                                      18,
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
              ),
              SizedBox(height: 16 * s),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('explore-scroll'),
                  controller: _scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(24 * s, 8 * s, 24 * s, 24 * s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_category == 'Semua' && _query.isEmpty) ...[
                        _banner(s),
                        SizedBox(height: 20 * s),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _query.isEmpty
                                  ? 'Lomba tersedia'
                                  : 'Hasil pencarian',
                              style: _text(18, 24, s, weight: FontWeight.w600),
                            ),
                          ),
                          SizedBox(width: 8 * s),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              '${results.length} lomba',
                              style: _text(12, 18, s, color: homeMuted),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8 * s),
                      Text(
                        'Pilih lomba sesuai minat dan skillmu.',
                        style: _text(12, 18, s, color: homeMuted),
                      ),
                      SizedBox(height: 20 * s),
                      if (_loading) const LinearProgressIndicator(minHeight: 2),
                      if (_error != null) ...[
                        Text(_error!, style: _text(12, 18, s, color: homeRed)),
                        SizedBox(height: 12 * s),
                      ],
                      if (results.isEmpty)
                        Container(
                          padding: EdgeInsets.all(20 * s),
                          decoration: BoxDecoration(
                            color: homeSurface,
                            borderRadius: BorderRadius.circular(20 * s),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Belum ada lomba yang cocok.',
                                style: _text(14, 22, s),
                              ),
                              SizedBox(height: 8 * s),
                              TextButton(
                                onPressed: _reset,
                                child: Text(
                                  'Tampilkan semua lomba',
                                  style: _text(
                                    13,
                                    20,
                                    s,
                                    color: homeRed,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      for (var i = 0; i < results.length; i++) ...[
                        if (i > 0) SizedBox(height: 16 * s),
                        _card(results[i], s),
                      ],
                    ],
                  ),
                ),
              ),
              if (!keyboard)
                StudentNavigation(
                  selected: 'Lomba',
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
  Widget _banner(double s) => Container(
    key: const ValueKey('explore-banner'),
    constraints: BoxConstraints(minHeight: 108 * s),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24 * s),
      gradient: temutimWarmRedGradient,
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: TemuTimWarmGradientArtwork()),
          ),
        ),
        Padding(
          padding: EdgeInsets.all(16 * s),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mulai dari lombanya.',
                      style: _text(
                        18,
                        24,
                        s,
                        color: Colors.white,
                        weight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8 * s),
                    Text(
                      'Pilih tantangan, lalu cari\nanggota untuk melengkapi tim.',
                      style: _text(12, 18, s, color: Colors.white),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12 * s),
              Image.asset(
                'assets/temutim/robot-search.png',
                width: 82 * s,
                height: 82 * s,
                fit: BoxFit.contain,
                semanticLabel: 'Maskot TemuTim sedang mencari lomba',
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _card(CompetitionPreview item, double s) => Material(
    color: Colors.white,
    elevation: 1,
    shadowColor: homeCardShadowColor,
    shape: homeCardShape(large: true),
    child: InkWell(
      key: ValueKey('explore-card-${item.id}'),
      onTap: () => _detail(item),
      borderRadius: BorderRadius.circular(24 * s),
      child: Container(
        constraints: BoxConstraints(minHeight: 208 * s),
        padding: EdgeInsets.all(16 * s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item.posterUrl != null) ...[
              CompetitionPosterImage(path: item.posterUrl, height: 170 * s),
              SizedBox(height: 12 * s),
            ],
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: 24 * s),
              child: Row(
                children: [
                  studentIcon('trophy', 18 * s, color: homeRed),
                  SizedBox(width: 8 * s),
                  Expanded(
                    child: Text(
                      item.type,
                      style: _text(
                        12,
                        18,
                        s,
                        color: homeRed,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 8 * s),
            Text(item.name, style: _text(18, 24, s, weight: FontWeight.w600)),
            SizedBox(height: 16 * s),
            _meta(
              _asset('detail-calendar', 18 * s),
              'Batas daftar · ${item.deadline}',
              s,
            ),
            SizedBox(height: 6 * s),
            _meta(
              studentIcon('users', 18 * s, color: homeMuted),
              '${item.teamSize} · Lintas prodi',
              s,
            ),
            SizedBox(height: 16 * s),
            InkWell(
              key: ValueKey('explore-detail-${item.id}'),
              onTap: () => _detail(item),
              borderRadius: BorderRadius.circular(8 * s),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: 40 * s),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Lihat detail lomba',
                        style: _text(
                          13,
                          20,
                          s,
                          color: homeRed,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    studentIcon('arrowright', 20 * s, color: homeRed),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _meta(Widget icon, String label, double s) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: 20 * s),
    child: Row(
      children: [
        icon,
        SizedBox(width: 8 * s),
        Expanded(
          child: Text(label, style: _text(12, 18, s, color: homeMuted)),
        ),
      ],
    ),
  );
}
