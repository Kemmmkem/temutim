import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/competition_preview.dart';
import '../models/competition_detail_data.dart';
import '../widgets/student_navigation.dart';
import '../services/team_repository.dart';
import 'create_team_page.dart';

class CompetitionDetailPage extends StatefulWidget {
  const CompetitionDetailPage({
    super.key,
    required this.competition,
    this.teams,
  });
  final CompetitionPreview competition;
  final TeamWorkspace? teams;
  @override
  State<CompetitionDetailPage> createState() => _CompetitionDetailPageState();
}

class _CompetitionDetailPageState extends State<CompetitionDetailPage> {
  CompetitionPreview get competition => widget.competition;
  bool _openingForm = false;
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
  Widget _icon(String name, double size, {Color color = homeMuted}) =>
      Image.asset(
        'assets/temutim/detail-$name.png',
        width: size,
        height: size,
        color: color,
        excludeFromSemantics: true,
      );

  Future<void> _prepare(BuildContext context) async {
    if (_openingForm) return;
    _openingForm = true;
    try {
      final destination = await Navigator.push<String>(
        context,
        MaterialPageRoute<String>(
          builder: (_) =>
              CreateTeamPage(competition: competition, teams: widget.teams),
        ),
      );
      if (context.mounted && destination != null) {
        Navigator.pop(context, destination);
      }
    } finally {
      _openingForm = false;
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
          final s = constraints.maxWidth / 390;
          final top = math.max(44 * s, MediaQuery.viewPaddingOf(context).top);
          final bottom = math.max(
            34 * s,
            MediaQuery.viewPaddingOf(context).bottom,
          );
          final copy = competition.detailData;
          return Column(
            children: [
              SizedBox(height: top),
              SizedBox(
                height: 64 * s,
                child: Padding(
                  padding: EdgeInsets.only(left: 16 * s, right: 24 * s),
                  child: Row(
                    children: [
                      Tooltip(
                        message: 'Kembali',
                        child: Semantics(
                          label: 'Kembali',
                          button: true,
                          child: InkWell(
                            key: const ValueKey('detail-back'),
                            borderRadius: BorderRadius.circular(22 * s),
                            onTap: () => Navigator.pop(context),
                            child: SizedBox(
                              width: 44 * s,
                              height: 44 * s,
                              child: Center(
                                child: _icon('back', 20 * s, color: homeInk),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8 * s),
                      Text(
                        'Detail lomba',
                        style: _text(16, 24, s, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('detail-scroll'),
                  padding: EdgeInsets.fromLTRB(24 * s, 8 * s, 24 * s, 24 * s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        key: const ValueKey('detail-hero'),
                        constraints: BoxConstraints(minHeight: 244 * s),
                        padding: EdgeInsets.all(20 * s),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24 * s),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  constraints: BoxConstraints(
                                    minWidth: 128 * s,
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16 * s,
                                    vertical: 5 * s,
                                  ),
                                  decoration: BoxDecoration(
                                    color: homePink,
                                    borderRadius: BorderRadius.circular(18 * s),
                                  ),
                                  child: Text(
                                    competition.type,
                                    textAlign: TextAlign.center,
                                    style: _text(
                                      12,
                                      18,
                                      s,
                                      color: homeRed,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                studentIcon(
                                  'trophy',
                                  28 * s,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                            SizedBox(height: 20 * s),
                            Text(
                              copy.title,
                              style: _text(
                                28,
                                36,
                                s,
                                color: Colors.white,
                                weight: FontWeight.w600,
                              ).copyWith(letterSpacing: -.5 * s),
                            ),
                            SizedBox(height: 14 * s),
                            Text(
                              copy.focus,
                              style: _text(14, 22, s, color: Colors.white),
                            ),
                            SizedBox(height: 8 * s),
                            Text(
                              'Pendaftaran lomba',
                              style: _text(12, 18, s, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 16 * s),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _fact(
                                'Batas daftar',
                                competition.deadline,
                                'calendar',
                                s,
                              ),
                            ),
                            SizedBox(width: 12 * s),
                            Expanded(
                              child: _fact(
                                'Anggota tim',
                                competition.teamSize,
                                'users',
                                s,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 24 * s),
                      Text(
                        'Tentang lomba',
                        style: _text(18, 24, s, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 8 * s),
                      Text(copy.about, style: _text(14, 22, s)),
                      SizedBox(height: 24 * s),
                      Text(
                        'Persyaratan tim',
                        style: _text(18, 24, s, weight: FontWeight.w600),
                      ),
                      for (final requirement in [
                        'Mahasiswa aktif S1/D4.',
                        'Tim boleh lintas program studi.',
                        'Satu mahasiswa tergabung dalam satu tim.',
                      ]) ...[
                        SizedBox(height: 16 * s),
                        ConstrainedBox(
                          constraints: BoxConstraints(minHeight: 30 * s),
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 4 * s),
                            child: Row(
                              children: [
                                _icon('check', 18 * s, color: homeRed),
                                SizedBox(width: 10 * s),
                                Expanded(
                                  child: Text(
                                    requirement,
                                    style: _text(14, 22, s),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: 24 * s),
                      Text(
                        'Skill yang saling melengkapi',
                        style: _text(18, 24, s, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 10 * s),
                      Wrap(
                        spacing: 8 * s,
                        runSpacing: 8 * s,
                        children: [
                          for (var i = 0; i < copy.skills.length; i++)
                            Container(
                              constraints: BoxConstraints(
                                minWidth: copy.widths[i] * s,
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: 14 * s,
                                vertical: 6 * s,
                              ),
                              decoration: BoxDecoration(
                                color: homePink,
                                borderRadius: BorderRadius.circular(18 * s),
                              ),
                              child: Text(
                                copy.skills[i],
                                textAlign: TextAlign.center,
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
                      SizedBox(height: 24 * s),
                      Container(
                        constraints: BoxConstraints(minHeight: 116 * s),
                        padding: EdgeInsets.symmetric(
                          horizontal: 14 * s,
                          vertical: 14 * s,
                        ),
                        decoration: BoxDecoration(
                          color: homeSurface,
                          borderRadius: BorderRadius.circular(20 * s),
                        ),
                        child: Row(
                          children: [
                            Image.asset(
                              'assets/temutim/robot.png',
                              width: 76 * s,
                              height: 76 * s,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            ),
                            SizedBox(width: 12 * s),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Mulai dari kebutuhan tim',
                                    style: _text(
                                      12,
                                      18,
                                      s,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                  SizedBox(height: 4 * s),
                                  Text(
                                    'Tentukan peran yang dibutuhkan, lalu pilih rekan yang melengkapimu.',
                                    style: _text(12, 18, s, color: homeMuted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20 * s),
                      Text(
                        'Periksa persyaratan dan tenggat sebelum membentuk tim.',
                        style: _text(12, 18, s, color: homeMuted),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                key: const ValueKey('detail-action-bar'),
                constraints: BoxConstraints(minHeight: 76 * s),
                padding: EdgeInsets.symmetric(
                  horizontal: 24 * s,
                  vertical: 13 * s,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: homeBorder)),
                ),
                child: FilledButton(
                  key: const ValueKey('detail-create-team'),
                  onPressed: () => _prepare(context),
                  style: FilledButton.styleFrom(
                    minimumSize: Size(double.infinity, 50 * s),
                    padding: EdgeInsets.symmetric(vertical: 10 * s),
                    backgroundColor: homeRed,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    textStyle: _text(16, 24, s, weight: FontWeight.w600),
                  ),
                  child: const Text('Bentuk Tim'),
                ),
              ),
              StudentNavigation(
                selected: 'Lomba',
                scale: s,
                onSelected: (tab) => Navigator.pop(context, tab),
              ),
              SizedBox(height: bottom),
            ],
          );
        },
      ),
    ),
  );

  Widget _fact(String label, String value, String icon, double s) => Container(
    constraints: BoxConstraints(minHeight: 76 * s),
    padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 12 * s),
    decoration: BoxDecoration(
      color: homeSurface,
      borderRadius: BorderRadius.circular(16 * s),
    ),
    child: Row(
      children: [
        icon == 'users'
            ? studentIcon('users', 18 * s, color: homeMuted)
            : _icon(icon, 18 * s),
        SizedBox(width: 8 * s),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: _text(12, 18, s, color: homeMuted)),
              SizedBox(height: 4 * s),
              Text(value, style: _text(12, 18, s, weight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    ),
  );
}
