import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/competition_preview.dart';
import '../models/competition_detail_data.dart';
import '../widgets/student_navigation.dart';
import '../widgets/competition_poster_image.dart';
import '../widgets/temutim_design_system.dart';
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

  String _eventHeadline(String intro, String fallback) {
    final branded = RegExp(
      r'NACOPS\s*\d+(?:\.\d+)?',
      caseSensitive: false,
    ).firstMatch(intro);
    if (branded != null) return branded.group(0)!.toUpperCase();
    final firstLine = intro.split(RegExp(r'[.!?\n]')).first.trim();
    if (firstLine.isEmpty) return fallback;
    final compact = firstLine.split(RegExp(r'\s+[–—-]\s+')).first.trim();
    return compact.length > 28 ? fallback : compact;
  }

  String _shortSubtheme(String value) {
    final normalized = value.toLowerCase();
    if (normalized.contains('social innovation')) return 'Social Innovation';
    if (normalized.contains('mental health')) return 'Mental Health';
    if (normalized.contains('green') && normalized.contains('economy')) {
      return 'Green Economy';
    }
    if (normalized.contains('sustainable food')) return 'Sustainable Food';
    return value;
  }

  String _themeLead(String value) {
    const splitAt = ' Empowering Ideas';
    final split = value.indexOf(splitAt);
    return split < 0 ? value : value.substring(0, split).trim();
  }

  String _themeSummary(String value) {
    const splitAt = ' Empowering Ideas';
    final split = value.indexOf(splitAt);
    return split < 0 ? '' : value.substring(split + 1).trim();
  }

  Future<void> _showPoster() async {
    if (competition.posterUrl == null) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: MediaQuery.sizeOf(dialogContext).height * .82,
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: .8,
                  maxScale: 4,
                  child: CompetitionPosterImage(
                    path: competition.posterUrl,
                    height: MediaQuery.sizeOf(dialogContext).height * .82,
                    radius: 0,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filledTonal(
                  tooltip: 'Tutup poster',
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
          final sections = CompetitionDescriptionSections.parse(copy.about);
          final eventTitle = _eventHeadline(sections.intro, competition.name);
          final structured =
              sections.theme.isNotEmpty ||
              sections.requirements.isNotEmpty ||
              sections.fees.isNotEmpty;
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
                        style: _text(16, 24, s, weight: FontWeight.w800),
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
                        constraints: BoxConstraints(minHeight: 148 * s),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22 * s),
                          gradient: temutimWarmRedGradient,
                        ),
                        child: Stack(
                          children: [
                            const Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: TemuTimWarmGradientArtwork(),
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                18 * s,
                                15 * s,
                                92 * s,
                                14 * s,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 13 * s,
                                      vertical: 4 * s,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(
                                        18 * s,
                                      ),
                                    ),
                                    child: Text(
                                      competition.type,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _text(
                                        11,
                                        16,
                                        s,
                                        color: homeRed,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 8 * s),
                                  Text(
                                    eventTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _text(
                                      25,
                                      31,
                                      s,
                                      color: Colors.white,
                                      weight: FontWeight.w800,
                                    ),
                                  ),
                                  SizedBox(height: 3 * s),
                                  Text(
                                    competition.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _text(
                                      12,
                                      17,
                                      s,
                                      color: Colors.white.withValues(alpha: .9),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              right: 72 * s,
                              top: 21 * s,
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                color: Colors.white,
                                size: 19 * s,
                              ),
                            ),
                            Positioned(
                              right: 8 * s,
                              bottom: 2 * s,
                              child: ExcludeSemantics(
                                child: _TrophyArtwork(size: 91 * s),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!structured) ...[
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
                      ],
                      SizedBox(height: structured ? 12 * s : 24 * s),
                      if (structured) ...[
                        if (sections.theme.isNotEmpty) ...[
                          _sectionCard(
                            s,
                            title: 'Tema lomba',
                            icon: Icons.auto_awesome_rounded,
                            iconColor: const Color(0xFFF2A900),
                            background: homePink,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _themeLead(sections.theme),
                                  style: _text(
                                    18,
                                    23,
                                    s,
                                    weight: FontWeight.w800,
                                    color: homeRed,
                                  ),
                                ),
                                if (_themeSummary(sections.theme).isNotEmpty)
                                  Text(
                                    _themeSummary(sections.theme),
                                    style: _text(13, 18, s, color: homeInk),
                                  ),
                                if (sections.subthemes.isNotEmpty) ...[
                                  SizedBox(height: 10 * s),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final gap = 6 * s;
                                      final width =
                                          (constraints.maxWidth - gap * 3) / 4;
                                      return Wrap(
                                        spacing: gap,
                                        runSpacing: gap,
                                        children: sections.subthemes
                                            .map(
                                              (item) => SizedBox(
                                                width: width,
                                                child: _subthemeChip(
                                                  _shortSubtheme(item),
                                                  s,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        SizedBox(height: 16 * s),
                        _sectionCard(
                          s,
                          title: 'Poster lomba',
                          icon: Icons.image_outlined,
                          trailing: IconButton(
                            tooltip: 'Buka poster penuh',
                            visualDensity: VisualDensity.compact,
                            onPressed: competition.posterUrl == null
                                ? null
                                : _showPoster,
                            icon: Icon(
                              Icons.open_in_full_rounded,
                              color: homeRed,
                              size: 18 * s,
                            ),
                          ),
                          child: GestureDetector(
                            onTap: competition.posterUrl == null
                                ? null
                                : _showPoster,
                            child: CompetitionPosterImage(
                              path: competition.posterUrl,
                              height: 350 * s,
                              radius: 14 * s,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        if (sections.requirements.isNotEmpty) ...[
                          SizedBox(height: 16 * s),
                          _sectionCard(
                            s,
                            title: 'Syarat utama',
                            icon: Icons.fact_check_outlined,
                            trailing: _chip('Tanpa SARA', s),
                            child: Column(
                              children: [
                                for (
                                  var i = 0;
                                  i < sections.requirements.length;
                                  i++
                                ) ...[
                                  _checkRow(sections.requirements[i], s),
                                  if (i < sections.requirements.length - 1)
                                    Padding(
                                      padding: EdgeInsets.only(left: 29 * s),
                                      child: Divider(
                                        height: 1,
                                        color: homeBorder,
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        if (sections.fees.isNotEmpty) ...[
                          SizedBox(height: 18 * s),
                          Text(
                            'Biaya pendaftaran',
                            style: _text(18, 24, s, weight: FontWeight.w600),
                          ),
                          SizedBox(height: 10 * s),
                          LayoutBuilder(
                            builder: (context, box) {
                              final columns = box.maxWidth >= 320 * s ? 3 : 1;
                              final width = columns == 1
                                  ? box.maxWidth
                                  : (box.maxWidth - 16 * s) / 3;
                              return Wrap(
                                spacing: 8 * s,
                                runSpacing: 8 * s,
                                children: sections.fees
                                    .map(
                                      (item) => SizedBox(
                                        width: width,
                                        child: _feeCard(item, s),
                                      ),
                                    )
                                    .toList(),
                              );
                            },
                          ),
                        ],
                        if (sections.payment.isNotEmpty) ...[
                          SizedBox(height: 12 * s),
                          _sectionCard(
                            s,
                            title: 'Pembayaran',
                            icon: Icons.account_balance_outlined,
                            child: _paymentDetails(sections.payment, s),
                          ),
                        ],
                        if (sections.links.isNotEmpty) ...[
                          SizedBox(height: 12 * s),
                          _sectionCard(
                            s,
                            title: 'Pendaftaran & Guidebook',
                            icon: Icons.link_rounded,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: sections.links
                                  .map((item) => _linkRow(item, s))
                                  .toList(),
                            ),
                          ),
                        ],
                        if (sections.contacts.isNotEmpty) ...[
                          SizedBox(height: 12 * s),
                          _sectionCard(
                            s,
                            title: 'Contact person',
                            icon: Icons.call_outlined,
                            child: Wrap(
                              spacing: 8 * s,
                              runSpacing: 8 * s,
                              children: sections.contacts
                                  .map(
                                    (item) => _contactCard(
                                      item,
                                      s,
                                      MediaQuery.sizeOf(context).width - 76 * s,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ],
                      ] else ...[
                        Text(
                          'Tentang lomba & S&K',
                          style: _text(18, 24, s, weight: FontWeight.w600),
                        ),
                        SizedBox(height: 8 * s),
                        Text(copy.about, style: _text(14, 22, s)),
                        if (competition.posterUrl != null) ...[
                          SizedBox(height: 16 * s),
                          _sectionCard(
                            s,
                            title: 'Poster lomba',
                            icon: Icons.image_outlined,
                            trailing: Icon(
                              Icons.open_in_full_rounded,
                              color: homeRed,
                              size: 18 * s,
                            ),
                            child: CompetitionPosterImage(
                              path: competition.posterUrl,
                              height: null,
                              radius: 14 * s,
                              fit: BoxFit.fitWidth,
                            ),
                          ),
                        ],
                        SizedBox(height: 24 * s),
                        Text(
                          'Persyaratan tim',
                          style: _text(18, 24, s, weight: FontWeight.w600),
                        ),
                        for (final item in [
                          'Mahasiswa aktif S1/D4.',
                          'Tim boleh lintas program studi.',
                          'Satu mahasiswa tergabung dalam satu tim.',
                        ]) ...[SizedBox(height: 12 * s), _checkRow(item, s)],
                      ],
                      if (!structured) ...[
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
                  child: const Text('Cari tim'),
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

  Widget _sectionCard(
    double s, {
    required String title,
    required IconData icon,
    required Widget child,
    Widget? trailing,
    Color background = Colors.white,
    Color iconColor = homeRed,
  }) => Container(
    padding: EdgeInsets.all(14 * s),
    decoration: background == Colors.white
        ? homeCardDecoration()
        : BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(18 * s),
            border: Border.all(color: homeBorder),
          ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 21 * s, color: iconColor),
            SizedBox(width: 9 * s),
            Expanded(
              child: Text(
                title,
                style: _text(16, 22, s, weight: FontWeight.w600),
              ),
            ),
            ?trailing,
          ],
        ),
        SizedBox(height: 12 * s),
        child,
      ],
    ),
  );

  Widget _checkRow(String value, double s) => Padding(
    padding: EdgeInsets.symmetric(vertical: 7 * s),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.check_circle_rounded, color: homeRed, size: 19 * s),
        SizedBox(width: 10 * s),
        Expanded(child: Text(value, style: _text(13, 19, s))),
      ],
    ),
  );

  Widget _subthemeChip(String value, double s) {
    final normalized = value.toLowerCase();
    final icon = normalized.contains('social')
        ? Icons.groups_outlined
        : normalized.contains('mental')
        ? Icons.favorite_border_rounded
        : normalized.contains('green')
        ? Icons.eco_outlined
        : Icons.restaurant_outlined;
    return Container(
      constraints: BoxConstraints(minHeight: 40 * s),
      padding: EdgeInsets.symmetric(horizontal: 6 * s, vertical: 6 * s),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE9ED),
        borderRadius: BorderRadius.circular(14 * s),
        border: Border.all(color: const Color(0xFFFFD0D9)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16 * s, color: homeRed),
          SizedBox(width: 4 * s),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _text(9, 11, s, color: homeInk, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String value, double s) => Container(
    padding: EdgeInsets.symmetric(horizontal: 11 * s, vertical: 7 * s),
    decoration: BoxDecoration(
      color: homePink,
      borderRadius: BorderRadius.circular(16 * s),
    ),
    child: Text(
      value,
      style: _text(11, 15, s, color: homeRed, weight: FontWeight.w500),
    ),
  );

  Widget _copyButton(String value, double s) => OutlinedButton.icon(
    onPressed: value.isEmpty
        ? null
        : () async {
            await Clipboard.setData(ClipboardData(text: value));
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Nomor rekening disalin')),
              );
            }
          },
    icon: Icon(Icons.copy_rounded, size: 16 * s),
    label: const Text('Salin'),
    style: OutlinedButton.styleFrom(
      foregroundColor: homeRed,
      side: const BorderSide(color: homeBorder),
      minimumSize: Size(64 * s, 56 * s),
      padding: EdgeInsets.symmetric(horizontal: 9 * s),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12 * s),
      ),
      textStyle: _text(11, 15, s, weight: FontWeight.w600),
    ),
  );

  Widget _feeCard(String value, double s) {
    final parts = value.split(':');
    var label = parts.first.trim();
    final detail = parts.length > 1 ? parts.sublist(1).join(':').trim() : '';
    var dates = '';
    final labelDates = RegExp(r'^(.*?)\s*\(([^()]*)\)\s*$').firstMatch(label);
    if (labelDates != null) {
      label = labelDates.group(1)!.trim();
      dates = labelDates.group(2)!.trim();
    }
    final amountMatch = RegExp(
      r'Rp\s?[\d.]+(?:\s?/[\w]+)?',
      caseSensitive: false,
    ).firstMatch(detail);
    final amount = amountMatch?.group(0) ?? detail;
    if (dates.isEmpty && amountMatch != null) {
      dates = detail.substring(0, amountMatch.start).trim();
    }
    dates = dates
        .replaceAll(RegExp(r'[()]'), '')
        .replaceAll(RegExp(r'\bNovember\b', caseSensitive: false), 'Nov')
        .replaceAll(RegExp(r'\bDesember\b', caseSensitive: false), 'Des')
        .replaceAll(RegExp(r'\bDecember\b', caseSensitive: false), 'Des')
        .replaceAll(RegExp(r'\bOktober\b', caseSensitive: false), 'Okt')
        .replaceAll(RegExp(r'\bOctober\b', caseSensitive: false), 'Okt')
        .replaceAll(RegExp(r'\s*-\s*'), ' – ')
        .trim();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9 * s, vertical: 8 * s),
      decoration: BoxDecoration(
        color: homePink,
        borderRadius: BorderRadius.circular(13 * s),
        border: Border.all(color: homeBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _text(12, 15, s, weight: FontWeight.w700),
          ),
          if (dates.isNotEmpty) ...[
            SizedBox(height: 4 * s),
            Row(
              children: [
                Icon(
                  Icons.calendar_month_rounded,
                  size: 13 * s,
                  color: homeRed,
                ),
                SizedBox(width: 4 * s),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      dates,
                      maxLines: 1,
                      softWrap: false,
                      style: _text(10, 13, s),
                    ),
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: 7 * s),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 5 * s, vertical: 4 * s),
            decoration: BoxDecoration(
              color: homeRed,
              borderRadius: BorderRadius.circular(8 * s),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                amount,
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.center,
                style: _text(
                  12,
                  15,
                  s,
                  color: Colors.white,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentDetails(List<String> values, double s) {
    final lines = values
        .expand((value) => value.split(RegExp(r'\s*·\s*|\s{2,}')))
        .toList();
    final bankLine = lines.firstWhere(
      (line) => RegExp(r'bank\s', caseSensitive: false).hasMatch(line),
      orElse: () => '',
    );
    final bank = bankLine.isEmpty ? '' : bankLine.split(':').first.trim();
    final accountMatch = RegExp(r'\d[\d\s-]{7,}\d')
        .firstMatch(values.join(' '));
    final account = accountMatch?.group(0)?.replaceAll(RegExp(r'\D'), '') ?? '';
    final owner = lines.firstWhere(
      (line) => line.toLowerCase().startsWith('a.n.'),
      orElse: () => '',
    );
    if (bank.isEmpty && account.isEmpty && owner.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: values
            .map(
              (v) => Padding(
                padding: EdgeInsets.only(bottom: 4 * s),
                child: Text(v, style: _text(13, 20, s)),
              ),
            )
            .toList(),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 42 * s,
          height: 42 * s,
          decoration: BoxDecoration(color: homePink, shape: BoxShape.circle),
          child: Icon(
            Icons.account_balance_rounded,
            color: homeRed,
            size: 22 * s,
          ),
        ),
        SizedBox(width: 11 * s),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                bank.isEmpty ? 'Pembayaran' : bank,
                style: _text(14, 19, s, weight: FontWeight.w600),
              ),
              if (account.isNotEmpty)
                SelectableText(
                  account,
                  style: _text(17, 22, s, weight: FontWeight.w700),
                ),
              if (owner.isNotEmpty)
                Text(owner, style: _text(12, 18, s, color: homeMuted)),
            ],
          ),
        ),
        SizedBox(width: 8 * s),
        _copyButton(account, s),
      ],
    );
  }

  Widget _linkRow(String value, double s) {
    final colon = value.indexOf(':');
    final label = colon > 0 ? value.substring(0, colon).trim() : 'Tautan';
    final url = colon > 0 ? value.substring(colon + 1).trim() : value;
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 7 * s),
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 9 * s),
      decoration: BoxDecoration(
        color: homePink,
        borderRadius: BorderRadius.circular(12 * s),
      ),
      child: Row(
        children: [
          Icon(
            label.toLowerCase().contains('guide')
                ? Icons.menu_book_rounded
                : Icons.description_outlined,
            size: 18 * s,
            color: homeRed,
          ),
          SizedBox(width: 8 * s),
          Text(label, style: _text(12, 17, s, weight: FontWeight.w500)),
          SizedBox(width: 8 * s),
          Expanded(
            child: SelectableText(
              url,
              textAlign: TextAlign.end,
              style: _text(11, 16, s, color: homeRed),
            ),
          ),
          SizedBox(width: 5 * s),
          Icon(Icons.open_in_new_rounded, size: 16 * s, color: homeRed),
        ],
      ),
    );
  }

  Widget _contactCard(String value, double s, double availableWidth) {
    final match = RegExp(r'^(.*?)\s*\((.*?)\)\s*$').firstMatch(value);
    final first = match?.group(1)?.trim() ?? value.trim();
    final second = match?.group(2)?.trim() ?? '';
    final firstLooksLikePhone = RegExp(r'\d{6,}').hasMatch(first);
    final number = match == null
        ? first
        : firstLooksLikePhone
        ? first
        : second;
    final name = match == null
        ? ''
        : firstLooksLikePhone
        ? second
        : first;
    // Leave a little spare room so Wrap can keep the second card on the same row
    // despite fractional device-pixel rounding.
    final width = availableWidth > 300 * s
        ? (availableWidth - 14 * s) / 2
        : availableWidth;
    return SizedBox(
      width: width,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 9 * s),
        decoration: BoxDecoration(
          color: homePink,
          borderRadius: BorderRadius.circular(13 * s),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (name.isNotEmpty)
              Text(name, style: _text(12, 17, s, weight: FontWeight.w600)),
            Row(
              children: [
                Icon(Icons.call_rounded, size: 15 * s, color: homeRed),
                SizedBox(width: 5 * s),
                Expanded(
                  child: SelectableText(number, style: _text(12, 17, s)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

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

class _TrophyArtwork extends StatelessWidget {
  const _TrophyArtwork({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _TrophyPainter()),
  );
}

class _TrophyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100;
    canvas.save();
    canvas.scale(scale, scale);
    final gold = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFF2A8), Color(0xFFFFC52E), Color(0xFFEF8B00)],
      stops: [0, .48, 1],
    ).createShader(const Rect.fromLTWH(20, 10, 60, 55));
    final cupPaint = Paint()..shader = gold;
    final handlePaint = Paint()
      ..shader = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    final leftHandle = Path()
      ..moveTo(30, 23)
      ..cubicTo(12, 19, 11, 29, 17, 40)
      ..cubicTo(20, 45, 25, 47, 33, 48);
    final rightHandle = Path()
      ..moveTo(70, 23)
      ..cubicTo(88, 19, 89, 29, 83, 40)
      ..cubicTo(80, 45, 75, 47, 67, 48);
    canvas.drawPath(leftHandle, handlePaint);
    canvas.drawPath(rightHandle, handlePaint);

    final bowl = Path()
      ..moveTo(29, 14)
      ..quadraticBezierTo(50, 8, 71, 14)
      ..lineTo(67, 38)
      ..cubicTo(65, 50, 58, 58, 50, 61)
      ..cubicTo(42, 58, 35, 50, 33, 38)
      ..close();
    canvas.drawPath(bowl, cupPaint);
    canvas.drawPath(
      bowl,
      Paint()
        ..color = const Color(0xFFFFF5C4).withValues(alpha: .72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final star = Path();
    for (var point = 0; point < 10; point++) {
      final angle = -math.pi / 2 + point * math.pi / 5;
      final radius = point.isEven ? 10.0 : 4.5;
      final x = 50 + math.cos(angle) * radius;
      final y = 33 + math.sin(angle) * radius;
      if (point == 0) {
        star.moveTo(x, y);
      } else {
        star.lineTo(x, y);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFF6C9));

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(46, 59, 8, 12),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFFFC52E),
    );
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF8C2638), Color(0xFF541A29)],
      ).createShader(const Rect.fromLTWH(25, 68, 50, 23));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(34, 69, 32, 8),
        const Radius.circular(2),
      ),
      basePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(27, 78, 46, 10),
        const Radius.circular(3),
      ),
      basePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(27, 78, 46, 10),
        const Radius.circular(3),
      ),
      Paint()
        ..color = const Color(0xFFFFD27A).withValues(alpha: .82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TrophyPainter oldDelegate) => false;
}
