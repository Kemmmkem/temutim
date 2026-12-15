import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/account_service.dart';
import '../models/lecturer_activity.dart';
import '../services/lecturer_activities.dart';
import '../services/lecturer_activity_repository.dart';
import '../services/supabase_lecturer_activity_repository.dart';
import '../widgets/lecturer_ui.dart';
import '../widgets/authenticated_brand_header.dart';
import '../widgets/temutim_design_system.dart';
import 'lecturer_needs_page.dart';
import 'lecturer_activity_detail_page.dart';
import 'lecturer_recommendations_page.dart';
import 'lecturer_profile_page.dart';
import 'lecturer_invitations_page.dart';
import '../models/lecturer_invitation_preview.dart';
import '../widgets/student_navigation.dart';

Widget _icon(String name, double size, {Color color = homeInk}) => Image.asset(
  'assets/temutim/lecturer-$name.png',
  width: size,
  height: size,
  color: color,
  excludeFromSemantics: true,
);

TextStyle _style(
  double size,
  double line, {
  Color color = homeInk,
  FontWeight weight = FontWeight.w400,
}) => TextStyle(
  fontFamily: 'Manrope',
  fontSize: size,
  height: line / size,
  color: color,
  fontWeight: weight,
);

class LecturerHomePage extends StatefulWidget {
  const LecturerHomePage({
    super.key,
    required this.user,
    this.repository,
    this.accounts,
    this.preview = false,
  });
  final LecturerActivityRepository? repository;
  final AccountService? accounts;
  final bool preview;
  final AccountUser user;
  @override
  State<LecturerHomePage> createState() => _LecturerHomePageState();
}

class _LecturerHomePageState extends State<LecturerHomePage> {
  final _scroll = ScrollController();
  final _invitations = LecturerInvitationPreviewSession();
  final _activitiesKey = GlobalKey();
  String _filter = 'Semua', _tab = 'Beranda';
  ActivityKind? _choice;
  late LecturerActivities _activities;
  bool _openingForm = false;
  @override
  void initState() {
    super.initState();
    _bind();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _bind() {
    _activities = LecturerActivities(
      uid: widget.user.uid,
      repository:
          widget.repository ??
          (widget.preview
              ? PreviewLecturerActivityRepository()
              : SupabaseLecturerActivityRepository(
                  client: Supabase.instance.client,
                )),
    );
    _activities.addListener(_changed);
    if (widget.user.isLecturer && widget.user.emailVerified) _activities.load();
  }

  bool _sheetOpen = false;
  @override
  void dispose() {
    _activities.removeListener(_changed);
    _activities.dispose();
    _invitations.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LecturerHomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.uid != widget.user.uid ||
        oldWidget.repository != widget.repository ||
        oldWidget.user.emailVerified != widget.user.emailVerified ||
        oldWidget.user.isLecturer != widget.user.isLecturer) {
      _activities.removeListener(_changed);
      _activities.dispose();
      _bind();
      _choice = null;
      _filter = 'Semua';
      _tab = 'Beranda';
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
  }

  Future<void> _show(String kind, [LecturerActivity? activity]) async {
    if (_sheetOpen ||
        _openingForm ||
        !widget.user.emailVerified ||
        !widget.user.isLecturer) {
      return;
    }
    if (kind == 'detail' && activity != null) {
      final result = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => LecturerActivityDetailPage(
            activity: activity,
            lecturerUid: widget.preview ? null : widget.user.uid,
            onFindStudents: () async {
              final destination = await Navigator.of(context)
                  .push<LecturerRecommendationDestination>(
                    MaterialPageRoute(
                      builder: (_) => LecturerRecommendationsPage(
                        activity: activity,
                        invitationSession: _invitations,
                        lecturerUid: widget.preview ? null : widget.user.uid,
                      ),
                    ),
                  );
              if (!mounted ||
                  destination == null ||
                  destination == LecturerRecommendationDestination.edit) {
                return;
              }
              Navigator.of(context).pop(switch (destination) {
                LecturerRecommendationDestination.home => 'Beranda',
                LecturerRecommendationDestination.invitations => 'Undangan',
                LecturerRecommendationDestination.profile => 'Profil',
                _ => 'Kegiatan',
              });
            },
          ),
        ),
      );
      if (mounted && result != null) {
        _navigate(result == 'recommendations' ? 'Kegiatan' : result);
      }
      return;
    }
    if (kind == 'Undangan') {
      _sheetOpen = true;
      String? destination;
      try {
        destination = await Navigator.of(context).push<String>(
          MaterialPageRoute(
            builder: (_) => LecturerInvitationsPage(
              preview: widget.preview,
              user: widget.user,
              session: _invitations,
            ),
          ),
        );
      } finally {
        _sheetOpen = false;
      }
      if (mounted && destination != null) _navigate(destination);
      return;
    }
    if (kind == 'Profil') {
      final destination = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) =>
              LecturerProfilePage(user: widget.user, accounts: widget.accounts),
        ),
      );
      if (mounted && destination != null) _navigate(destination);
      return;
    }
    _sheetOpen = true;
    try {
      final choice = await showModalBottomSheet<ActivityKind>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        barrierColor: homeInk.withValues(alpha: .45),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (_) => _LecturerSheet(
          kind: kind,
          activity: activity,
          user: widget.user,
          choice: _choice,
          onChoice: (value) {
            if (mounted) _choice = value;
          },
        ),
      );
      if (choice != null && mounted) {
        _sheetOpen = false;
        _openingForm = true;
        final controller = _activities;
        try {
          final result = await Navigator.of(context).push<LecturerNeedResult>(
            MaterialPageRoute(
              builder: (_) => LecturerNeedsPage(
                preview: widget.preview,
                user: widget.user,
                activities: controller,
                initialKind: choice,
              ),
            ),
          );
          if (mounted && identical(controller, _activities) && result != null) {
            if (result.saved != null) setState(() => _filter = 'Semua');
            _openingForm = false;
            _navigate(result.destination);
          }
        } finally {
          _openingForm = false;
        }
      }
    } finally {
      _sheetOpen = false;
    }
  }

  void _navigate(String value) {
    if (_sheetOpen) return;
    if (value == 'Undangan' || value == 'Profil') {
      _show(value);
      return;
    }
    setState(() => _tab = value);
    if (value == 'Beranda') {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      final target = _activitiesKey.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.user.isLecturer || !widget.user.emailVerified) {
      return Scaffold(
        appBar: AppBar(title: const Text('Beranda Dosen')),
        body: const Center(
          child: Text('Halaman ini memerlukan akun dosen terverifikasi.'),
        ),
      );
    }
    final s = math.min(MediaQuery.sizeOf(context).width / 390, 1.2);
    final padding = MediaQuery.paddingOf(context);
    final selected = _activities.items
        .where((a) => _filter == 'Semua' || a.kind.label == _filter)
        .toList();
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
            SizedBox(height: padding.top + 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AuthenticatedBrandHeader(
                role: AuthenticatedHeaderRole.lecturer,
                trailing: IconButton(
                  tooltip: 'Profil dosen',
                  onPressed: () => _show('Profil'),
                  style: IconButton.styleFrom(
                    backgroundColor: homePink,
                    minimumSize: Size(40 * s, 40 * s),
                  ),
                  icon: Text(
                    widget.user.name.trim().isEmpty
                        ? 'D'
                        : widget.user.name
                              .trim()
                              .characters
                              .first
                              .toUpperCase(),
                    style: _style(14 * s, 20 * s, color: homeRed),
                  ),
                ),
              ),
            ),
            const SizedBox(height: authenticatedHeaderContentGap),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(20 * s, 10 * s, 20 * s, 24 * s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _hero(s),
                    SizedBox(height: 16 * s),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _metric(
                            _activities.loaded
                                ? '${_activities.items.length}'
                                : '—',
                            'Kegiatan dibuat',
                            'bookopen',
                            s,
                          ),
                        ),
                        SizedBox(width: 12 * s),
                        Expanded(
                          child: _metric(
                            _activities.loaded
                                ? '${_activities.items.fold(0, (v, a) => v + a.studentCount)}'
                                : '—',
                            'Posisi mahasiswa',
                            'users',
                            s,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20 * s),
                    Column(
                      key: _activitiesKey,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Kegiatanmu',
                              style: _style(
                                18 * s,
                                24 * s,
                                weight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _activities.loaded
                                  ? '${selected.length} kegiatan'
                                  : '— kegiatan',
                              style: _style(12 * s, 18 * s, color: homeMuted),
                            ),
                          ],
                        ),
                        SizedBox(height: 12 * s),
                        LayoutBuilder(
                          builder: (_, c) => Wrap(
                            spacing: 8 * s,
                            runSpacing: 8 * s,
                            children: [
                              for (final f in [
                                ('Semua', 68.0),
                                ('Karya ilmiah', 118.0),
                                ('Pengabdian', 140.0),
                              ])
                                Semantics(
                                  selected: _filter == f.$1,
                                  button: true,
                                  child: InkWell(
                                    key: ValueKey('lecturer-filter-${f.$1}'),
                                    onTap: () => setState(() => _filter = f.$1),
                                    borderRadius: BorderRadius.circular(22 * s),
                                    child: Container(
                                      constraints: BoxConstraints(
                                        minHeight: 44 * s,
                                        minWidth: math.min(
                                          f.$2 * s,
                                          c.maxWidth,
                                        ),
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10 * s,
                                        vertical: 12 * s,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _filter == f.$1
                                            ? homeRed
                                            : homeSurface,
                                        borderRadius: BorderRadius.circular(
                                          22 * s,
                                        ),
                                      ),
                                      child: Text(
                                        f.$1,
                                        textAlign: TextAlign.center,
                                        style: _style(
                                          12 * s,
                                          18 * s,
                                          color: _filter == f.$1
                                              ? Colors.white
                                              : homeMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(height: 16 * s),
                        if (_activities.loading)
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        if (_activities.error != null) ...[
                          Text(
                            _activities.error!,
                            style: _style(13 * s, 20 * s, color: homeRed),
                          ),
                          TextButton(
                            onPressed: () => _activities.load(refresh: true),
                            child: const Text('Muat ulang kegiatan'),
                          ),
                        ],
                        if (_activities.loaded && selected.isEmpty)
                          Container(
                            padding: EdgeInsets.all(20 * s),
                            decoration: BoxDecoration(
                              color: homeSurface,
                              borderRadius: BorderRadius.circular(20 * s),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _activities.items.isEmpty
                                      ? 'Belum ada kegiatan'
                                      : 'Belum ada kegiatan ${_filter.toLowerCase()}',
                                  style: _style(
                                    16 * s,
                                    24 * s,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 8 * s),
                                Text(
                                  'Buat kebutuhan untuk memulai kolaborasi bersama mahasiswa.',
                                  style: _style(
                                    14 * s,
                                    22 * s,
                                    color: homeMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        for (final a in selected) ...[
                          _activity(a, s),
                          SizedBox(height: 16 * s),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            LecturerNavigation(
              selected: _tab == 'Kegiatan' ? 'Beranda' : _tab,
              onSelected: _navigate,
              scale: s,
            ),
            SizedBox(height: math.max(34 * s, padding.bottom)),
          ],
        ),
      ),
    );
  }

  Widget _hero(double s) => ClipRRect(
    borderRadius: BorderRadius.circular(24 * s),
    child: Container(
      constraints: BoxConstraints(minHeight: 202 * s),
      padding: EdgeInsets.fromLTRB(20 * s, 20 * s, 16 * s, 8 * s),
      decoration: const BoxDecoration(gradient: temutimWarmRedGradient),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, ${widget.user.name.trim().isEmpty ? 'Dosen' : widget.user.name.trim()}',
                style: _style(12 * s, 18 * s, color: Colors.white),
              ),
              SizedBox(height: 8 * s),
              Text(
                'Bangun kolaborasi\nbersama mahasiswa.',
                style: _style(
                  24 * s,
                  30 * s,
                  color: Colors.white,
                  weight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 16 * s),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: 156 * s),
                        child: _button(
                          'Buat kebutuhan',
                          () => _show('choice'),
                          s,
                          inverse: true,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 116 * s),
                ],
              ),
            ],
          ),
          Positioned(
            right: -14 * s,
            bottom: -20 * s,
            width: 154 * s,
            height: 154 * s,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0xB3FFD58A), Color(0x00FF9B62)],
                  stops: [0, 1],
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: -4 * s,
            width: 126 * s,
            height: 126 * s,
            child: Image.asset(
              'assets/temutim/robot-lecturer-collaboration-invite.png',
              fit: BoxFit.contain,
              semanticLabel: 'Maskot TemuTim mengajak kolaborasi',
            ),
          ),
        ],
      ),
    ),
  );

  Widget _metric(String value, String label, String icon, double s) =>
      Container(
        padding: EdgeInsets.symmetric(vertical: 12 * s, horizontal: 16 * s),
        decoration: BoxDecoration(
          color: homeSurface,
          borderRadius: BorderRadius.circular(20 * s),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: _style(24 * s, 30 * s, weight: FontWeight.w600),
                  ),
                ),
                _icon(icon, 20 * s, color: homeMuted),
              ],
            ),
            SizedBox(height: 4 * s),
            Text(label, style: _style(12 * s, 18 * s, color: homeMuted)),
          ],
        ),
      );

  Widget _activity(LecturerActivity a, double s) => Material(
    color: Colors.white,
    elevation: 1,
    shadowColor: lecturerCardShadowColor,
    shape: lecturerCardShape(large: true),
    child: InkWell(
      key: ValueKey('lecturer-activity-${a.id}'),
      borderRadius: BorderRadius.circular(24 * s),
      onTap: () => _show('detail', a),
      child: Padding(
        padding: EdgeInsets.all(16 * s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28 * s,
                  height: 28 * s,
                  decoration: BoxDecoration(
                    color: a.kind == ActivityKind.scientific
                        ? homePink
                        : const Color(0xFFF1F0FA),
                    borderRadius: BorderRadius.circular(10 * s),
                  ),
                  alignment: Alignment.center,
                  child: _icon(a.kind.icon, 18 * s, color: homeRed),
                ),
                SizedBox(width: 8 * s),
                Flexible(
                  child: Text(
                    a.kind.label,
                    style: _style(12 * s, 18 * s, color: homeRed),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10 * s),
            Text(
              a.title,
              style: _style(18 * s, 24 * s, weight: FontWeight.w600),
            ),
            SizedBox(height: 12 * s),
            Text(
              'Mencari mahasiswa',
              style: _style(12 * s, 18 * s, color: homeRed),
            ),
            SizedBox(height: 8 * s),
            Text(
              '${a.studentCount} mahasiswa · ${a.roleSummary}',
              style: _style(12 * s, 18 * s, color: homeMuted),
            ),
            SizedBox(height: 8 * s),
            Text(
              '${a.hasCustomSchedule ? a.period : '${a.kind.weeks} minggu'} · ${a.workMode}',
              style: _style(12 * s, 18 * s, color: homeMuted),
            ),
            SizedBox(height: 16 * s),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: 32 * s),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Lihat ringkasan',
                      style: _style(
                        13 * s,
                        20 * s,
                        color: homeRed,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _icon('arrowright', 20 * s, color: homeRed),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _button(
  String text,
  VoidCallback? onPressed,
  double s, {
  bool inverse = false,
}) => FilledButton(
  onPressed: onPressed,
  style: FilledButton.styleFrom(
    backgroundColor: inverse ? Colors.white : homeRed,
    foregroundColor: inverse ? homeRed : Colors.white,
    elevation: 0,
    minimumSize: Size(0, 50 * s),
    padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 12 * s),
    shape: const StadiumBorder(),
    textStyle: _style(14 * s, 22 * s, weight: FontWeight.w600),
  ),
  child: Text(text, textAlign: TextAlign.center),
);

class _LecturerSheet extends StatefulWidget {
  const _LecturerSheet({
    required this.kind,
    required this.user,
    required this.choice,
    required this.onChoice,
    this.activity,
  });
  final String kind;
  final AccountUser user;
  final LecturerActivity? activity;
  final ActivityKind? choice;
  final ValueChanged<ActivityKind> onChoice;
  @override
  State<_LecturerSheet> createState() => _LecturerSheetState();
}

class _LecturerSheetState extends State<_LecturerSheet> {
  late ActivityKind? _choice = widget.choice;
  bool _closing = false;
  void _close() {
    if (_closing || !ModalRoute.of(context)!.isCurrent) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = math.min(MediaQuery.sizeOf(context).width / 390, 1.2);
    final a = widget.activity;
    final title = switch (widget.kind) {
      'choice' => 'Jenis kegiatan',
      'detail' => 'Ringkasan kegiatan',
      'Undangan' => 'Undangan mahasiswa',
      _ => 'Profil dosen',
    };
    final choice = _choice;
    Widget text(
      String value,
      double size,
      double line, {
      Color color = homeInk,
      bool bold = false,
    }) => Text(
      value,
      style: _style(
        size * s,
        line * s,
        color: color,
        weight: bold ? FontWeight.w600 : FontWeight.w400,
      ),
    );
    Widget gap(double height) => SizedBox(height: height * s);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: math.min(
          (widget.kind == 'choice' || widget.kind == 'detail' ? 570 : 480) * s,
          MediaQuery.sizeOf(context).height * .94,
        ),
        maxHeight: MediaQuery.sizeOf(context).height * .94,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24 * s,
          14 * s,
          24 * s,
          math.max(34 * s, MediaQuery.paddingOf(context).bottom),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: text(title, 18, 24, bold: true)),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: _close,
                  icon: _icon('x', 20 * s),
                ),
              ],
            ),
            if (widget.kind == 'choice') ...[
              gap(12),
              text(
                'Untuk kegiatan apa kamu membutuhkan bantuan mahasiswa?',
                14,
                22,
                color: homeMuted,
              ),
              gap(16),
              for (final option in ActivityKind.values) ...[
                Semantics(
                  button: true,
                  selected: _choice == option,
                  child: InkWell(
                    key: ValueKey('lecturer-choice-${option.id}'),
                    borderRadius: BorderRadius.circular(20 * s),
                    onTap: () {
                      setState(() => _choice = option);
                      widget.onChoice(option);
                    },
                    child: Container(
                      constraints: BoxConstraints(minHeight: 80 * s),
                      padding: EdgeInsets.all(16 * s),
                      decoration: BoxDecoration(
                        color: _choice == option ? homePink : homeSurface,
                        border: Border.all(
                          color: _choice == option ? homeRed : homeBorder,
                        ),
                        borderRadius: BorderRadius.circular(20 * s),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36 * s,
                            height: 36 * s,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12 * s),
                            ),
                            child: _icon(option.icon, 22 * s, color: homeRed),
                          ),
                          SizedBox(width: 12 * s),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                text(option.label, 16, 24, bold: true),
                                gap(4),
                                text(
                                  option.id == 'scientific'
                                      ? 'Riset, analisis, dan penulisan'
                                      : 'Edukasi dan kegiatan masyarakat',
                                  12,
                                  18,
                                  color: homeMuted,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8 * s),
                          Container(
                            width: 20 * s,
                            height: 20 * s,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _choice == option
                                  ? homeRed
                                  : Colors.transparent,
                              border: Border.all(
                                color: _choice == option ? homeRed : homeMuted,
                              ),
                            ),
                            child: _choice == option
                                ? _icon('check', 14 * s, color: Colors.white)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                gap(12),
              ],
              gap(4),
              Container(
                padding: EdgeInsets.symmetric(
                  vertical: 12 * s,
                  horizontal: 16 * s,
                ),
                decoration: BoxDecoration(
                  color: homeSurface,
                  borderRadius: BorderRadius.circular(16 * s),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    text(
                      choice == null
                          ? 'Pilih jenis kegiatan'
                          : '${choice.label} dipilih',
                      13,
                      20,
                      bold: true,
                    ),
                    gap(4),
                    text(
                      choice?.roles.map((r) => r.title).join(' · ') ?? 'Kebutuhan disesuaikan dengan tujuan kegiatan dan kontribusi mahasiswa.',
                      12,
                      18,
                      color: homeMuted,
                    ),
                  ],
                ),
              ),
              gap(12),
              text(
                'Lengkapi detail kegiatan pada langkah berikutnya.',
                12,
                18,
                color: homeMuted,
              ),
              gap(16),
            ] else if (widget.kind == 'detail' && a != null) ...[
              gap(12),
              text(a.kind.label, 12, 18, color: homeRed),
              gap(16),
              text(a.title, 24, 30, bold: true),
              gap(8),
              text(a.description, 14, 22, color: homeMuted),
              gap(20),
              text(
                '${a.studentCount} mahasiswa dibutuhkan',
                16,
                24,
                bold: true,
              ),
              gap(6),
              if (a.roleGroups == null)
                text(a.roleSummary, 14, 22, color: homeMuted)
              else
                for (final role in a.roles) ...[
                  text(
                    '${role.title} · ${role.quantity} mahasiswa',
                    14,
                    22,
                    bold: true,
                  ),
                  gap(4),
                  text(role.skill, 12, 18, color: homeMuted),
                  gap(12),
                ],
              gap(16),
              Row(
                children: [
                  _icon('clock', 18 * s, color: homeMuted),
                  SizedBox(width: 8 * s),
                  Expanded(
                    child: text(
                      '${a.hasCustomSchedule ? a.period : '${a.kind.weeks} minggu'} · ${a.workMode}',
                      12,
                      18,
                      color: homeMuted,
                    ),
                  ),
                ],
              ),
              gap(16),
              text(
                'Dosen meninjau profil dan portofolio sebelum menentukan mahasiswa yang diundang.',
                14,
                22,
                color: homeMuted,
              ),
              gap(12),
              text(a.period, 12, 18, color: homeMuted),
              gap(20),
            ] else if (widget.kind == 'Undangan') ...[
              gap(24),
              Center(
                child: SizedBox(
                  height: 56 * s,
                  child: Center(child: _icon('mail', 40 * s, color: homeRed)),
                ),
              ),
              gap(20),
              Center(
                child: text('Belum ada undangan terkirim', 18, 24, bold: true),
              ),
              gap(8),
              Text(
                'Mahasiswa akan muncul di sini setelah kamu mengirim undangan untuk kegiatan.',
                textAlign: TextAlign.center,
                style: _style(14 * s, 22 * s, color: homeMuted),
              ),
              gap(16),
              text(
                'Pratinjau; pengiriman undangan dosen belum aktif.',
                12,
                18,
                color: homeMuted,
              ),
              gap(24),
            ] else ...[
              gap(20),
              Container(
                padding: EdgeInsets.all(16 * s),
                decoration: BoxDecoration(
                  color: homeSurface,
                  borderRadius: BorderRadius.circular(20 * s),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    text(
                      widget.user.name.isEmpty ? 'Dosen' : widget.user.name,
                      18,
                      24,
                      bold: true,
                    ),
                    gap(6),
                    text(
                      'Dosen · Universitas Pendidikan Indonesia',
                      12,
                      18,
                      color: homeMuted,
                    ),
                  ],
                ),
              ),
              gap(20),
              text('Email kampus', 13, 20, bold: true),
              gap(6),
              text(widget.user.email, 14, 22),
              if (widget.user.nip.isNotEmpty) ...[
                gap(16),
                text('NIP', 13, 20, bold: true),
                gap(6),
                text(widget.user.nip, 14, 22),
              ],
              gap(24),
            ],
            if (widget.kind == 'choice')
              _button(
                'Lanjut',
                _choice == null
                    ? null
                    : () {
                        if (_closing) return;
                        _closing = true;
                        Navigator.of(context).pop(_choice);
                      },
                s,
              )
            else
              _button('Kembali ke Beranda', _close, s),
          ],
        ),
      ),
    );
  }
}
