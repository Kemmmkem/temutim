import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/lecturer_activity.dart';
import '../services/account_service.dart';
import '../services/lecturer_activities.dart';
import '../services/lecturer_activity_repository.dart';
import '../widgets/student_navigation.dart';
import '../widgets/lecturer_ui.dart';
import '../widgets/lecturer_role_fields.dart';
import '../widgets/lecturer_date_range.dart';
import 'lecturer_recommendations_page.dart';

class LecturerNeedResult {
  const LecturerNeedResult(this.destination, {this.saved});
  final String destination;
  final LecturerActivity? saved;
}

class LecturerNeedsPage extends StatefulWidget {
  const LecturerNeedsPage({
    super.key,
    required this.user,
    required this.activities,
    required this.initialKind,
    this.today,
    this.preview = false,
  });
  final AccountUser user;
  final LecturerActivities activities;
  final ActivityKind initialKind;
  final DateTime? today;
  final bool preview;
  @override
  State<LecturerNeedsPage> createState() => _LecturerNeedsPageState();
}

class _LecturerNeedsPageState extends State<LecturerNeedsPage> {
  final _detail = GlobalKey<FormState>(), _scroll = ScrollController();
  final _title = TextEditingController(),
      _description = TextEditingController();
  late ActivityKind _kind = widget.initialKind;
  late final DateTime _today = widget.today ?? DateTime.now();
  late final List<DateTime> _dates = activityDatePresets(_today);
  DateTime? _start, _end;
  final _hoursText = TextEditingController();
  int? get _hours => int.tryParse(_hoursText.text);
  bool get _scheduleReady =>
      _start != null &&
      _end != null &&
      !_start!.isBefore(activityDay(_today)) &&
      !_end!.isBefore(_start!) &&
      _hours != null &&
      _hours! >= 1 &&
      _hours! <= 168;
  String get _scheduleHint => _start == null || _end == null
      ? 'Pilih tanggal mulai dan selesai dahulu.'
      : _hours == null || _hours! < 1 || _hours! > 168
      ? 'Isi komitmen per minggu dahulu.'
      : 'Tinjau brief sebelum mencari mahasiswa.';
  late final String _id = widget.activities.newId();
  String _mode = 'Daring';
  int _step = 0, _furthest = 0;
  final _countText = TextEditingController();
  List<ActivityRole> _roles = [];
  int? get _count => int.tryParse(_countText.text);
  bool _hasSaved = false;
  bool _quantityError = false,
      _saving = false,
      _closing = false,
      _allowPop = false,
      _reviewing = false,
      _askingExit = false;
  bool get _dirty =>
      _title.text.isNotEmpty ||
      _description.text.isNotEmpty ||
      _countText.text.isNotEmpty ||
      _roles.isNotEmpty ||
      _start != null ||
      _end != null ||
      _hoursText.text.isNotEmpty ||
      _mode != 'Daring';
  bool get _allowed =>
      widget.user.emailVerified &&
      widget.user.isLecturer &&
      widget.activities.uid == widget.user.uid;
  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _countText.dispose();
    _hoursText.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _exit(String destination) async {
    if (_saving || _closing || _askingExit) return;
    _askingExit = true;
    try {
      if (_dirty) {
        bool dialogClosing = false;
        void finishDialog(BuildContext c, bool leave) {
          if (dialogClosing || !ModalRoute.of(c)!.isCurrent) return;
          dialogClosing = true;
          Navigator.pop(c, leave);
        }

        final leave = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Keluar dari form?'),
            content: Text(
              _hasSaved
                  ? 'Perubahan sejak penyimpanan terakhir mungkin belum disimpan. Kegiatan yang sudah disimpan tetap ada.'
                  : 'Kebutuhan ini belum disimpan. Tetap di sini untuk melanjutkan isianmu.',
            ),
            actions: [
              TextButton(
                onPressed: () => finishDialog(c, false),
                child: const Text('Lanjut mengisi'),
              ),
              TextButton(
                onPressed: () => finishDialog(c, true),
                child: const Text('Keluar dari form'),
              ),
            ],
          ),
        );
        if (leave != true) return;
      }
      if (mounted) {
        _closing = true;
        setState(() => _allowPop = true);
        Navigator.of(context).pop(LecturerNeedResult(destination));
      }
    } finally {
      _askingExit = false;
    }
  }

  void _go(int next) {
    if (_saving) return;
    if (next > _step) {
      if (_step == 0 && !_detail.currentState!.validate()) return;
      if (next >= 2 &&
          (_count == null ||
              _count! < 1 ||
              _count! > 100 ||
              _roles.isEmpty ||
              _roles.fold<int>(0, (n, r) => n + r.quantity) != _count)) {
        setState(() {
          _quantityError = true;
          _step = 1;
        });
        return;
      }
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _step = next;
      _furthest = math.max(_furthest, next);
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _back() {
    if (_saving) return;
    if (_step > 0) {
      _go(_step - 1);
    } else {
      _exit('Beranda');
    }
  }

  LecturerActivity get _value => LecturerActivity(
    id: _id,
    kind: _kind,
    title: _title.text.trim(),
    description: _description.text.trim(),
    studentCount: _count ?? 0,
    startDate: _start ?? _dates.first,
    endDate: _end,
    hoursPerWeek: _hours ?? 0,
    workMode: _mode,
    roleGroups: List.unmodifiable(_roles),
  );
  Future<void> _review() async {
    if (_reviewing || _saving || !_allowed || !_scheduleReady) return;
    final value = _value;
    if (!value.isValid) {
      _go(0);
      return;
    }
    FocusScope.of(context).unfocus();
    _reviewing = true;
    try {
      final saved = await showModalBottomSheet<LecturerActivity>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        barrierColor: homeInk.withValues(alpha: .45),
        enableDrag: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (_) => LecturerNeedReview(
          value: value,
          activities: widget.activities,
          onBusy: (v) {
            if (mounted) setState(() => _saving = v);
          },
        ),
      );
      if (saved != null && mounted) {
        _hasSaved = true;
        final destination = await Navigator.of(context)
            .push<LecturerRecommendationDestination>(
              MaterialPageRoute(
                builder: (_) => LecturerRecommendationsPage(
                  activity: saved,
                  lecturerUid: widget.preview ? null : widget.user.uid,
                ),
              ),
            );
        if (!mounted ||
            destination == null ||
            destination == LecturerRecommendationDestination.edit) {
          return;
        }
        _closing = true;
        setState(() => _allowPop = true);
        Navigator.of(context).pop(
          LecturerNeedResult(switch (destination) {
            LecturerRecommendationDestination.home => 'Beranda',
            LecturerRecommendationDestination.invitations => 'Undangan',
            LecturerRecommendationDestination.profile => 'Profil',
            _ => 'Kegiatan',
          }, saved: saved),
        );
      }
    } finally {
      _reviewing = false;
    }
  }

  void _selectDate(DateTime date) {
    FocusScope.of(context).unfocus();
    setState(() {
      if (_start == null || _end != null || date.isBefore(_start!)) {
        _start = date;
        _end = null;
      } else {
        _end = date;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kebutuhan kegiatan')),
        body: const Center(
          child: Text('Masuk dengan akun dosen terverifikasi terlebih dahulu.'),
        ),
      );
    }
    final s = math.min(MediaQuery.sizeOf(context).width / 390, 1.2),
        padding = MediaQuery.paddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final compactForm =
        MediaQuery.sizeOf(context).height < 640 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.4;
    Widget gap(double h) => SizedBox(height: h * s);
    return PopScope(
      canPop: _allowPop && !_saving,
      onPopInvokedWithResult: (popped, result) {
        if (!popped) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              if (keyboard)
                Container(
                  color: homeRed,
                  padding: EdgeInsets.only(top: padding.top),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali langkah',
                        onPressed: _saving ? null : _back,
                        icon: lecturerIcon(
                          'arrowleft',
                          20 * s,
                          color: Colors.white,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          [
                            'Detail kegiatan',
                            'Kebutuhan mahasiswa',
                            'Waktu pelaksanaan',
                          ][_step],
                          style: lecturerText(
                            18 * s,
                            24 * s,
                            color: Colors.white,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      SizedBox(width: 16 * s),
                    ],
                  ),
                )
              else
                _header(s, math.max(44 * s, padding.top)),
              if (!keyboard)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24 * s,
                    (_step == 2 ? 16 : 4) * s,
                    24 * s,
                    4 * s,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++) ...[
                        if (i > 0) SizedBox(width: 9 * s),
                        Expanded(
                          child: Opacity(
                            opacity: i > _furthest ? .5 : 1,
                            child: _chip(
                              ['1. Detail', '2. Mahasiswa', '3. Waktu'][i],
                              _step == i,
                              i <= _furthest ? () => _go(i) : null,
                              s,
                              key: ValueKey('need-step-$i'),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('need-scroll'),
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(24 * s, 16 * s, 24 * s, 24 * s),
                  child: Form(
                    key: _detail,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _step == 0
                          ? [
                              _label('Jenis kegiatan', s),
                              gap(8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final kind in ActivityKind.values) ...[
                                    if (kind != ActivityKind.values.first)
                                      SizedBox(width: 12 * s),
                                    Expanded(
                                      child: Semantics(
                                        button: true,
                                        selected: _kind == kind,
                                        child: InkWell(
                                          key: ValueKey('need-kind-${kind.id}'),
                                          onTap: () => setState(() {
                                            _kind = kind;
                                          }),
                                          borderRadius: BorderRadius.circular(
                                            18 * s,
                                          ),
                                          child: Container(
                                            constraints: BoxConstraints(
                                              minHeight: 70 * s,
                                            ),
                                            padding: EdgeInsets.all(12 * s),
                                            decoration: BoxDecoration(
                                              color: _kind == kind
                                                  ? homePink
                                                  : homeSurface,
                                              border: Border.all(
                                                color: _kind == kind
                                                    ? homeRed
                                                    : homeBorder,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(18 * s),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    lecturerIcon(
                                                      kind.icon,
                                                      18 * s,
                                                      color: homeRed,
                                                    ),
                                                    SizedBox(width: 8 * s),
                                                    Expanded(
                                                      child: Text(
                                                        kind.label,
                                                        style: lecturerText(
                                                          13 * s,
                                                          20 * s,
                                                          weight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                gap(4),
                                                Text(
                                                  kind ==
                                                          ActivityKind
                                                              .scientific
                                                      ? 'Riset dan penulisan'
                                                      : 'Kegiatan masyarakat',
                                                  style: lecturerText(
                                                    12 * s,
                                                    18 * s,
                                                    color: homeMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              gap(20),
                              _field(
                                'Judul kegiatan',
                                'Tulis judul kegiatan',
                                _title,
                                s,
                                'need-title',
                                120,
                              ),
                              gap(16),
                              _field(
                                'Deskripsi kegiatan',
                                'Jelaskan tujuan dan bantuan\nyang kamu butuhkan.',
                                _description,
                                s,
                                'need-description',
                                2000,
                                multiline: true,
                              ),
                              gap(12),
                              Text(
                                'Mulai dengan judul kegiatanmu.',
                                style: lecturerText(
                                  12 * s,
                                  18 * s,
                                  color: homeMuted,
                                ),
                              ),
                            ]
                          : _step == 1
                          ? [
                              LecturerRoleFields(
                                countController: _countText,
                                kind: _kind,
                                roles: _roles,
                                showError: _quantityError,
                                onCountChanged: (_) =>
                                    setState(() => _quantityError = false),
                                onRolesChanged: (v) => setState(() {
                                  _roles = v;
                                  _quantityError = false;
                                }),
                              ),
                            ]
                          : [
                              Text(
                                'Atur waktu kolaborasi',
                                style: lecturerText(
                                  18 * s,
                                  24 * s,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              gap(8),
                              Text(
                                'Sesuaikan periode dan komitmen waktu\nagar mahasiswa dapat menilai kesiapannya.',
                                style: lecturerText(
                                  14 * s,
                                  22 * s,
                                  color: homeMuted,
                                ),
                              ),
                              gap(20),
                              _label('Periode kegiatan', s),
                              gap(8),
                              LecturerDateRange(
                                today: _today,
                                initialMonth: _dates.first,
                                start: _start,
                                end: _end,
                                onSelected: _selectDate,
                                scale: s,
                              ),
                              gap(24),
                              _label('Komitmen per minggu', s),
                              gap(8),
                              TextFormField(
                                key: const ValueKey('need-hours'),
                                controller: _hoursText,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(3),
                                ],
                                textInputAction: TextInputAction.done,
                                onChanged: (_) => setState(() {}),
                                style: lecturerText(14 * s, 22 * s),
                                decoration: roleInput(
                                  'Masukkan jumlah jam',
                                  s,
                                  suffix: 'jam/minggu',
                                ),
                              ),
                              if (_hoursText.text.isNotEmpty &&
                                  (_hours == null ||
                                      _hours! < 1 ||
                                      _hours! > 168)) ...[
                                gap(6),
                                Text(
                                  'Isi antara 1 dan 168 jam per minggu.',
                                  style: lecturerText(
                                    12 * s,
                                    18 * s,
                                    color: homeRed,
                                  ),
                                ),
                              ],
                              gap(20),
                              _label('Metode kegiatan', s),
                              gap(8),
                              Row(
                                children: [
                                  for (final m in [
                                    'Daring',
                                    'Luring',
                                    'Hybrid',
                                  ]) ...[
                                    if (m != 'Daring') SizedBox(width: 9 * s),
                                    Expanded(
                                      child: _chip(
                                        m,
                                        _mode == m,
                                        () => setState(() => _mode = m),
                                        s,
                                        key: ValueKey('need-mode-$m'),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              gap(12),
                              Text(
                                _mode == 'Daring'
                                    ? 'Kolaborasi dilakukan secara daring.'
                                    : _mode == 'Luring'
                                    ? 'Pertemuan dilakukan di Kampus UPI Bandung.'
                                    : 'Kolaborasi daring dan pertemuan di\nKampus UPI Bandung.',
                                style: lecturerText(
                                  12 * s,
                                  18 * s,
                                  color: homeMuted,
                                ),
                              ),
                              gap(20),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16 * s,
                                  vertical: 14 * s,
                                ),
                                decoration: BoxDecoration(
                                  color: homePink,
                                  borderRadius: BorderRadius.circular(20 * s),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${_kind.label} · $_count mahasiswa',
                                      style: lecturerText(
                                        13 * s,
                                        20 * s,
                                        color: homeRed,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    gap(4),
                                    Text(
                                      _title.text,
                                      style: lecturerText(14 * s, 22 * s),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                    ),
                  ),
                ),
              ),
              Container(
                constraints: BoxConstraints(
                  minHeight: (keyboard ? 66 : 86) * s,
                ),
                padding: EdgeInsets.fromLTRB(24 * s, 8 * s, 24 * s, 8 * s),
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButtonTheme(
                      data: FilledButtonThemeData(
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.disabled)
                                ? const Color(0xffd7dce3)
                                : null,
                          ),
                          foregroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.disabled)
                                ? homeMuted
                                : null,
                          ),
                        ),
                      ),
                      child: lecturerButton(
                        _step == 2 ? 'Tinjau kebutuhan' : 'Lanjut',
                        _saving || (_step == 2 && !_scheduleReady)
                            ? null
                            : () => _step == 2 ? _review() : _go(_step + 1),
                        s,
                        key: const ValueKey('need-next'),
                      ),
                    ),
                    if (!keyboard) gap(4),
                    if (!keyboard)
                      Text(
                        _step == 2
                            ? _scheduleHint
                            : 'Lengkapi bagian ini untuk melanjutkan.',
                        textAlign: TextAlign.center,
                        style: lecturerText(12 * s, 18 * s, color: homeMuted),
                      ),
                  ],
                ),
              ),
              if (!keyboard && !compactForm) ...[
                LecturerNavigation(
                  selected: 'Kegiatan',
                  onSelected: _exit,
                  scale: s,
                  enabled: !_saving,
                ),
                // Navigation already owns its visual breathing room. Reserve
                // only the device safe area here so compact screens do not
                // overflow when large text makes the header taller.
                SizedBox(height: padding.bottom),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String value, double s) =>
      Text(value, style: lecturerText(13 * s, 20 * s, weight: FontWeight.w600));
  Widget _field(
    String label,
    String hint,
    TextEditingController c,
    double s,
    String key,
    int limit, {
    bool multiline = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _label(label, s),
      SizedBox(height: 8 * s),
      TextFormField(
        key: ValueKey(key),
        controller: c,
        minLines: multiline ? 3 : 1,
        maxLines: multiline ? null : 1,
        textCapitalization: TextCapitalization.sentences,
        style: lecturerText(14 * s, 22 * s),
        validator: (v) => v == null || v.trim().isEmpty
            ? (multiline ? 'Isi deskripsi kegiatan.' : 'Isi judul kegiatan.')
            : v.length > limit
            ? 'Maksimal $limit karakter.'
            : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: lecturerText(14 * s, 22 * s, color: homeMuted),
          filled: true,
          fillColor: homeSurface,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 20 * s,
            vertical: (multiline ? 25 : 17) * s,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular((multiline ? 24 : 28) * s),
            borderSide: const BorderSide(color: homeBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular((multiline ? 24 : 28) * s),
            borderSide: const BorderSide(color: homeBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular((multiline ? 24 : 28) * s),
            borderSide: const BorderSide(color: homeRed),
          ),
        ),
      ),
    ],
  );
  Widget _chip(
    String label,
    bool selected,
    VoidCallback? onTap,
    double s, {
    Key? key,
  }) => Semantics(
    selected: selected,
    button: true,
    enabled: onTap != null,
    child: Material(
      color: selected ? homeRed : homeSurface,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? homeRed : homeBorder),
      ),
      child: InkWell(
        key: key,
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          constraints: BoxConstraints(minHeight: 44 * s),
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(vertical: 10 * s, horizontal: 8 * s),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: lecturerText(
              13 * s,
              20 * s,
              color: selected ? Colors.white : homeMuted,
              weight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    ),
  );
  Widget _header(double s, double top) {
    final heading = [
      'Detail kegiatan',
      'Kebutuhan mahasiswa',
      'Waktu pelaksanaan',
    ][_step];
    final painter = TextPainter(
      text: TextSpan(
        text: heading,
        style: lecturerText(
          24 * s,
          30 * s,
          weight: FontWeight.w700,
        ).copyWith(fontFamily: 'Inter'),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: 272 * s);
    final h = math.max(120 * s, 62 * s + painter.height + 28 * s);
    painter.dispose();
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF781D32), homeRed, Color(0xFFED8294)],
          stops: [0, .68, 1],
        ),
      ),
      child: Column(
        children: [
          SizedBox(height: top),
          SizedBox(
            height: h,
            child: Stack(
              children: [
                Positioned(
                  left: 16 * s,
                  top: 8 * s,
                  child: IconButton(
                    tooltip: 'Kembali langkah',
                    onPressed: _saving ? null : _back,
                    icon: lecturerIcon(
                      'arrowleft',
                      20 * s,
                      color: Colors.white,
                    ),
                  ),
                ),
                Positioned(
                  left: 68 * s,
                  top: 21 * s,
                  right: 24 * s,
                  child: Text(
                    'KEBUTUHAN KEGIATAN',
                    style: lecturerText(12 * s, 18 * s, color: Colors.white),
                  ),
                ),
                Positioned(
                  left: 24 * s,
                  top: 62 * s,
                  width: 272 * s,
                  child: Text(
                    heading,
                    style: lecturerText(
                      24 * s,
                      30 * s,
                      color: Colors.white,
                      weight: FontWeight.w700,
                    ).copyWith(fontFamily: 'Inter'),
                  ),
                ),
                Positioned(
                  right: 20 * s,
                  top: 49 * s,
                  child: Image.asset(
                    'assets/temutim/robot.png',
                    width: 60 * s,
                    height: 60 * s,
                    excludeFromSemantics: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LecturerNeedReview extends StatefulWidget {
  const LecturerNeedReview({
    super.key,
    required this.value,
    required this.activities,
    required this.onBusy,
  });
  final LecturerActivity value;
  final LecturerActivities activities;
  final ValueChanged<bool> onBusy;
  @override
  State<LecturerNeedReview> createState() => _LecturerNeedReviewState();
}

class _LecturerNeedReviewState extends State<LecturerNeedReview> {
  bool _busy = false, _closing = false;
  String? _error;
  void _close() {
    if (_busy || _closing || !ModalRoute.of(context)!.isCurrent) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (!mounted || _busy || _closing || !ModalRoute.of(context)!.isCurrent) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    widget.onBusy(true);
    try {
      final saved = await widget.activities.save(widget.value);
      if (mounted) {
        _closing = true;
        Navigator.of(context).pop(saved);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ActivityProblem
              ? e.message
              : 'Kebutuhan belum tersimpan. Coba lagi.',
        );
      }
    } finally {
      widget.onBusy(false);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.value,
        s = math.min(MediaQuery.sizeOf(context).width / 390, 1.2);
    Widget gap(double h) => SizedBox(height: h * s);
    Widget text(
      String v,
      double size,
      double line, {
      Color color = homeInk,
      bool bold = false,
    }) => Text(
      v,
      style: lecturerText(
        size * s,
        line * s,
        color: color,
        weight: bold ? FontWeight.w600 : FontWeight.w400,
      ),
    );
    return PopScope(
      canPop: !_busy,
      onPopInvokedWithResult: (popped, result) {
        if (popped) _closing = true;
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .94,
        ),
        child: SingleChildScrollView(
          key: const ValueKey('need-review-scroll'),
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
                  Expanded(
                    child: text('Ringkasan kebutuhan', 18, 24, bold: true),
                  ),
                  IconButton(
                    tooltip: 'Tutup ringkasan',
                    onPressed: _busy ? null : _close,
                    icon: lecturerIcon('x', 20 * s),
                  ),
                ],
              ),
              gap(12),
              text(a.kind.label, 12, 18, color: homeRed),
              gap(8),
              text(a.title, 24, 30, bold: true),
              gap(8),
              text(a.description, 14, 22, color: homeMuted),
              gap(16),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 16 * s,
                  vertical: 14 * s,
                ),
                decoration: BoxDecoration(
                  color: homeSurface,
                  borderRadius: BorderRadius.circular(20 * s),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    text('${a.studentCount} mahasiswa', 16, 24, bold: true),
                    gap(8),
                    for (final role in a.roles) ...[
                      text(
                        a.roleGroups == null
                            ? role.title
                            : '${role.title} · ${role.quantity} mahasiswa',
                        14,
                        22,
                        color: homeMuted,
                      ),
                      text(role.skill, 14, 22, color: homeMuted),
                    ],
                  ],
                ),
              ),
              gap(16),
              text(a.period, 14, 22),
              gap(6),
              text(
                '${a.hoursPerWeek} jam per minggu',
                14,
                22,
                color: homeMuted,
              ),
              gap(6),
              text(a.workMode, 14, 22, color: homeMuted),
              gap(20),
              text(
                'Kamu tetap meninjau profil dan memilih mahasiswa yang akan diundang.',
                14,
                22,
                color: homeMuted,
              ),
              if (_error != null) ...[
                gap(16),
                Semantics(
                  liveRegion: true,
                  child: text(_error!, 13, 20, color: homeRed),
                ),
              ],
              gap(20),
              lecturerButton(
                _busy ? 'Menyimpan…' : 'Cari mahasiswa',
                _busy ? null : _save,
                s,
                key: const ValueKey('need-save'),
              ),
              gap(8),
              TextButton(
                onPressed: _busy ? null : _close,
                child: const Text(
                  'Kembali ke form',
                  style: TextStyle(color: homeRed),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
