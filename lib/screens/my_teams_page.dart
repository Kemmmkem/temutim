import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/team_need.dart';
import '../services/team_repository.dart';
import '../widgets/student_navigation.dart';
import 'create_team_page.dart';
import 'candidate_recommendations_page.dart';

class MyTeamsPage extends StatefulWidget {
  const MyTeamsPage({super.key, this.teams, required this.ownerName});
  final TeamWorkspace? teams;
  final String ownerName;
  @override
  State<MyTeamsPage> createState() => _MyTeamsPageState();
}

class _MyTeamsPageState extends State<MyTeamsPage> {
  bool _editing = false;
  @override
  void initState() {
    super.initState();
    widget.teams?.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.teams?.load();
    });
  }

  void _update() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.teams?.removeListener(_update);
    super.dispose();
  }

  Future<void> _edit(TeamNeed team) async {
    if (_editing) return;
    _editing = true;
    String? destination;
    try {
      destination = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => CreateTeamPage(
            competition: team.competition,
            teams: widget.teams,
          ),
        ),
      );
    } finally {
      _editing = false;
    }
    if (mounted && destination != null && destination != 'Tim') {
      Navigator.pop(context, destination);
    }
  }

  Future<void> _recommend(TeamNeed team) async {
    if (_editing) return;
    _editing = true;
    RecommendationDestination? destination;
    try {
      destination = await Navigator.push<RecommendationDestination>(
        context,
        MaterialPageRoute(
          builder: (_) => CandidateRecommendationsPage(need: team),
        ),
      );
    } finally {
      _editing = false;
    }
    if (!mounted) return;
    if (destination == RecommendationDestination.editNeeds) {
      await _edit(team);
    } else if (destination?.tab != null && destination!.tab != 'Tim') {
      Navigator.pop(context, destination.tab);
    }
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
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
    ),
    child: Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final s = constraints.maxWidth / 390;
          final teams = widget.teams;
          return Column(
            children: [
              SizedBox(
                height: math.max(44 * s, MediaQuery.viewPaddingOf(context).top),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16 * s),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.pop(context),
                      icon: Image.asset(
                        'assets/temutim/detail-back.png',
                        width: 20 * s,
                        height: 20 * s,
                      ),
                    ),
                    SizedBox(width: 8 * s),
                    Expanded(
                      child: Text(
                        'Tim saya',
                        style: _text(16, 24, s, weight: FontWeight.w600),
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
                  child: ListView(
                    padding: EdgeInsets.all(24 * s),
                    children: [
                      if (teams?.loading == true)
                        Padding(
                          padding: EdgeInsets.all(24 * s),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (teams?.error != null) ...[
                        Text(
                          teams!.error!,
                          style: _text(14, 22, s, color: homeRed),
                        ),
                        TextButton(
                          onPressed: () => teams.load(refresh: true),
                          child: const Text('Muat ulang tim'),
                        ),
                      ] else if (teams == null || teams.items.isEmpty) ...[
                        studentIcon('users', 48 * s, color: homeRed),
                        SizedBox(height: 20 * s),
                        Text(
                          'Belum ada tim',
                          textAlign: TextAlign.center,
                          style: _text(22, 30, s, weight: FontWeight.w600),
                        ),
                        SizedBox(height: 8 * s),
                        Text(
                          'Pilih lomba, lalu tentukan kebutuhan timmu.',
                          textAlign: TextAlign.center,
                          style: _text(14, 22, s, color: homeMuted),
                        ),
                        SizedBox(height: 24 * s),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, 'Lomba'),
                          style: FilledButton.styleFrom(
                            backgroundColor: homeRed,
                            foregroundColor: Colors.white,
                            minimumSize: Size.fromHeight(50 * s),
                          ),
                          child: const Text('Jelajahi lomba'),
                        ),
                      ] else
                        for (final team in teams.items) ...[
                          Container(
                            padding: EdgeInsets.all(20 * s),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24 * s),
                              border: Border.all(color: homeBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  team.name,
                                  style: _text(
                                    22,
                                    30,
                                    s,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 4 * s),
                                Text(
                                  team.competition.name,
                                  style: _text(14, 22, s, color: homeMuted),
                                ),
                                SizedBox(height: 16 * s),
                                Text(
                                  '1 anggota · Kamu pembuat tim',
                                  style: _text(13, 20, s),
                                ),
                                SizedBox(height: 8 * s),
                                Text(
                                  'Masih membutuhkan ${team.additionalMembers} anggota',
                                  style: _text(14, 22, s, color: homeRed),
                                ),
                                SizedBox(height: 20 * s),
                                Text(
                                  'Anggota tim',
                                  style: _text(
                                    16,
                                    24,
                                    s,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 12 * s),
                                Container(
                                  padding: EdgeInsets.all(12 * s),
                                  decoration: BoxDecoration(
                                    color: homeSurface,
                                    borderRadius: BorderRadius.circular(16 * s),
                                  ),
                                  child: Row(
                                    children: [
                                      studentIcon('userround', 22 * s),
                                      SizedBox(width: 12 * s),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              widget.ownerName,
                                              style: _text(
                                                14,
                                                22,
                                                s,
                                                weight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              team.role,
                                              style: _text(
                                                12,
                                                18,
                                                s,
                                                color: homeMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 20 * s),
                                Text(
                                  'Skill anggota yang dicari',
                                  style: _text(
                                    14,
                                    22,
                                    s,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 8 * s),
                                Wrap(
                                  spacing: 8 * s,
                                  runSpacing: 8 * s,
                                  children: [
                                    for (final skill in team.skills)
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 12 * s,
                                          vertical: 8 * s,
                                        ),
                                        decoration: BoxDecoration(
                                          color: homePink,
                                          borderRadius: BorderRadius.circular(
                                            18 * s,
                                          ),
                                        ),
                                        child: Text(
                                          skill,
                                          style: _text(
                                            12,
                                            18,
                                            s,
                                            color: homeRed,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                SizedBox(height: 20 * s),
                                FilledButton(
                                  key: ValueKey(
                                    'recommend-team-${team.competitionId}',
                                  ),
                                  onPressed: () => _recommend(team),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: homeRed,
                                    foregroundColor: Colors.white,
                                    minimumSize: Size.fromHeight(50 * s),
                                  ),
                                  child: const Text('Cari anggota'),
                                ),
                                SizedBox(height: 8 * s),
                                OutlinedButton(
                                  key: ValueKey(
                                    'edit-team-${team.competitionId}',
                                  ),
                                  onPressed: () => _edit(team),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: homeRed,
                                    side: const BorderSide(color: homeRed),
                                    minimumSize: Size.fromHeight(48 * s),
                                  ),
                                  child: const Text('Ubah kebutuhan tim'),
                                ),
                                SizedBox(height: 8 * s),
                                Text(
                                  'Belum ada undangan dikirim. Lomba memakai data contoh.',
                                  style: _text(12, 18, s, color: homeMuted),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 16 * s),
                        ],
                    ],
                  ),
                ),
              ),
              StudentNavigation(
                selected: 'Tim',
                onSelected: (tab) {
                  if (tab != 'Tim') Navigator.pop(context, tab);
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
