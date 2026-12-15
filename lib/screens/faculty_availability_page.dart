import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/lecturer_activity.dart';
import '../models/lecturer_role_catalog.dart';
import '../models/student_directory.dart';
import '../models/student_profile.dart';
import '../services/account_service.dart';
import '../services/student_directory_repository.dart';
import '../widgets/student_navigation.dart';
import '../widgets/lecturer_ui.dart';
import '../widgets/lecturer_date_range.dart';
import '../widgets/faculty_readiness_review.dart';

class FacultyAvailabilityPage extends StatefulWidget {
  const FacultyAvailabilityPage({
    super.key,
    required this.user,
    required this.profile,
    this.repository,
  });
  final AccountUser user;
  final StudentProfile profile;
  final StudentDirectoryRepository? repository;
  @override
  State<FacultyAvailabilityPage> createState() =>
      _FacultyAvailabilityPageState();
}

class _FacultyAvailabilityPageState extends State<FacultyAvailabilityPage> {
  late final _repository =
      widget.repository ??
      SupabaseStudentDirectoryRepository(client: Supabase.instance.client);
  final _hours = TextEditingController();
  late final _experience = TextEditingController(
    text: widget.profile.experience,
  );
  final _types = <String>{}, _skills = <String>{}, _modes = <String>{};
  bool _active = false, _loading = true, _busy = false, _loadFailed = false;
  StudentDirectoryEntry? _saved;
  DateTimeRange? _range;
  DateTime? _rangeStart;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _hours.dispose();
    _experience.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entry = await _repository.loadOwn(widget.user.uid);
      if (!mounted) return;
      _saved = entry;
      _active = entry?.active ?? false;
      _skills
        ..clear()
        ..addAll(
          entry?.skillIds ??
              widget.profile.skillIds.where(lecturerSkills.containsKey),
        );
      if (entry != null) {
        _types.addAll(entry.activityTypes);
        _modes.addAll(entry.workModes);
        _hours.text = '${entry.hoursPerWeek}';
        _experience.text = entry.experience;
        _range = DateTimeRange(start: entry.startDate, end: entry.endDate);
        _rangeStart = entry.startDate;
      }
      _loadFailed = false;
    } catch (e) {
      _loadFailed = true;
      _error = e is DirectoryProblem
          ? e.message
          : 'Kesiapan belum dimuat. Coba lagi.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _selectDate(DateTime date) {
    if (_busy) return;
    setState(() {
      if (_rangeStart == null ||
          _range != null ||
          date.isBefore(_rangeStart!)) {
        _rangeStart = date;
        _range = null;
      } else {
        _range = DateTimeRange(start: _rangeStart!, end: date);
      }
    });
  }

  Future<void> _save() async {
    if (_busy || _loading || _loadFailed) return;
    if (!_active) {
      if (_saved == null) {
        Navigator.pop(context);
        return;
      }
      setState(() {
        _busy = true;
        _error = null;
      });
      try {
        await _repository.setActive(widget.user.uid, false);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          setState(
            () => _error = e is DirectoryProblem
                ? e.message
                : 'Belum tersimpan. Coba lagi.',
          );
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }
    final range = _range;
    if (range == null) {
      setState(() => _error = 'Pilih periode tersedia terlebih dahulu.');
      return;
    }
    final entry = StudentDirectoryEntry(
      uid: widget.user.uid,
      fullName: widget.profile.fullName,
      programStudyId: widget.profile.programStudyId,
      skillIds: _skills.toList(),
      experience: _experience.text,
      active: true,
      activityTypes: _types.toList(),
      startDate: activityDay(range.start),
      endDate: activityDay(range.end),
      hoursPerWeek: int.tryParse(_hours.text) ?? 0,
      workModes: _modes.toList(),
    );
    if (!entry.isValid || entry.endDate.isBefore(activityDay(DateTime.now()))) {
      setState(
        () => _error = 'Lengkapi jenis kegiatan, 1–6 skill, jadwal, metode, dan 1–168 jam per minggu.',
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Theme(
        data: _theme(ctx),
        // Cancelling the review leaves the current form intact.
        child: FacultyReadinessReview(
          entry: entry,
          onCancel: () => Navigator.pop(ctx, false),
          onAllow: () => Navigator.pop(ctx, true),
        ),
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repository.publish(entry);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is DirectoryProblem
              ? e.message
              : 'Belum tersimpan. Isianmu tetap ada.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  ThemeData _theme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: homeRed,
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: homeInk,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Manrope',
        bodyColor: homeInk,
        displayColor: homeInk,
      ),
      dividerColor: homeBorder,
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  Widget _label(String value, {String? help}) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: lecturerText(14, 22, weight: FontWeight.w600)),
        if (help != null) ...[
          const SizedBox(height: 4),
          Text(help, style: lecturerText(12, 20, color: homeMuted)),
        ],
      ],
    ),
  );

  InputDecoration _input(
    String hint, {
    String? suffix,
    bool multiline = false,
  }) => InputDecoration(
    hintText: hint,
    suffixText: suffix,
    hintStyle: lecturerText(14, 22, color: homeMuted),
    suffixStyle: lecturerText(12, 20, color: homeMuted),
    filled: true,
    fillColor: homeSurface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(multiline ? 20 : 28),
      borderSide: const BorderSide(color: homeBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(multiline ? 20 : 28),
      borderSide: const BorderSide(color: homeBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(multiline ? 20 : 28),
      borderSide: const BorderSide(color: homeRed),
    ),
  );

  Widget _chips(
    Map<String, String> options,
    Set<String> selected, {
    int? max,
  }) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: options.entries.map((item) {
      final chosen = selected.contains(item.key);
      return FilterChip(
        label: Text(item.value),
        selected: chosen,
        showCheckmark: false,
        labelStyle: lecturerText(
          12,
          20,
          color: chosen ? homeRed : homeMuted,
          weight: FontWeight.w500,
        ),
        backgroundColor: homeSurface,
        selectedColor: homePink,
        shape: const StadiumBorder(),
        side: BorderSide(color: chosen ? homeRed : homeBorder),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        materialTapTargetSize: MaterialTapTargetSize.padded,
        onSelected: _busy || _loading
            ? null
            : (value) => setState(() {
                if (!value) {
                  selected.remove(item.key);
                } else if (max == null || selected.length < max) {
                  selected.add(item.key);
                }
              }),
      );
    }).toList(),
  );

  Widget _availabilityCard() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: homeSurface,
      border: Border.all(color: homeBorder),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ketersediaan',
          style: lecturerText(14, 20, weight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'Terbuka untuk\nkegiatan dosen',
                style: lecturerText(14, 22),
              ),
            ),
            const SizedBox(width: 12),
            Semantics(
              label: 'Terbuka untuk kegiatan dosen',
              child: Transform.scale(
                scale: .85,
                child: Switch(
                  value: _active,
                  activeThumbColor: Colors.white,
                  activeTrackColor: homeRed,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: homeMuted,
                  trackOutlineColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                  onChanged: _busy || _loadFailed
                      ? null
                      : (value) => setState(() => _active = value),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _active ? homeRed : homeMuted,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _active
                    ? 'Terbuka untuk kegiatan dosen'
                    : 'Belum menerima undangan dosen',
                style: lecturerText(
                  12,
                  20,
                  color: _active ? homeRed : homeMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _active
              ? 'Lengkapi kesiapanmu agar dosen dapat menemukan profil yang sesuai.'
              : 'Aktifkan untuk mengatur skill dan waktu luang yang boleh dilihat dosen.',
          style: lecturerText(12, 20, color: homeMuted),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.user.isLecturer || !widget.user.emailVerified) {
      return const Scaffold(
        body: Center(
          child: Text('Halaman ini memerlukan akun mahasiswa terverifikasi.'),
        ),
      );
    }
    return Theme(
      data: _theme(context),
      child: PopScope(
        canPop: !_busy,
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            titleSpacing: 8,
            title: Text(
              'Kesiapan kegiatan dosen',
              style: lecturerText(18, 24, weight: FontWeight.w600),
            ),
            leading: IconButton(
              tooltip: 'Kembali ke pengaturan',
              onPressed: _busy ? null : () => Navigator.pop(context),
              icon: Image.asset(
                'assets/temutim/detail-back.png',
                width: 20,
                height: 20,
                excludeFromSemantics: true,
              ),
            ),
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: homeBorder)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                child: FilledButton(
                  onPressed: _busy || _loading || _loadFailed ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: homeRed,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xffd8dce2),
                    disabledForegroundColor: homeMuted,
                    minimumSize: const Size.fromHeight(50),
                    elevation: 0,
                    shape: const StadiumBorder(),
                    textStyle: lecturerText(16, 24, weight: FontWeight.w600),
                  ),
                  child: Text(_busy ? 'Menyimpan…' : 'Simpan kesiapan'),
                ),
              ),
            ),
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator(color: homeRed))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                  children: [
                    Text(
                      'Tentukan kesiapanmu.',
                      style: lecturerText(
                        24,
                        32,
                        weight: FontWeight.w700,
                      ).copyWith(fontFamily: 'Inter'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Dosen dapat menemukan dan mengundangmu sesuai skill dan waktu yang kamu pilih.',
                      style: lecturerText(14, 22, color: homeMuted),
                    ),
                    const SizedBox(height: 24),
                    _availabilityCard(),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: homePink,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Image.asset(
                            'assets/temutim/settings-keyround.png',
                            width: 20,
                            height: 20,
                            color: homeRed,
                            excludeFromSemantics: true,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'NIM, email, dan file portofolio tidak dibagikan.',
                              style: lecturerText(12, 20, color: homeMuted),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          _error!,
                          style: lecturerText(12, 20, color: homeRed),
                        ),
                      ),
                    if (_loadFailed)
                      TextButton(
                        onPressed: _load,
                        child: const Text('Muat ulang kesiapan'),
                      ),
                    if (_active && !_loadFailed) ...[
                      _label(
                        'Jenis kegiatan',
                        help: 'Pilih kegiatan yang ingin kamu ikuti.',
                      ),
                      _chips(const {
                        'scientific': 'Karya ilmiah',
                        'community': 'Pengabdian',
                      }, _types),
                      _label(
                        'Skill kegiatan',
                        help: 'Pilih maksimal 6 skill yang kamu kuasai.',
                      ),
                      _chips(lecturerSkills, _skills, max: 6),
                      _label('Periode tersedia'),
                      Text(
                        'Pilih tanggal mulai, lalu tanggal selesai. Geser kalender untuk mengganti bulan.',
                        style: lecturerText(12, 20, color: homeMuted),
                      ),
                      const SizedBox(height: 12),
                      IgnorePointer(
                        ignoring: _busy,
                        child: LecturerDateRange(
                          today: DateTime.now(),
                          initialMonth:
                              _rangeStart != null &&
                                  !_rangeStart!.isBefore(
                                    activityDay(DateTime.now()),
                                  )
                              ? _rangeStart!
                              : DateTime.now(),
                          start: _rangeStart,
                          end: _range?.end,
                          onSelected: _selectDate,
                          scale: 1,
                        ),
                      ),
                      _label('Waktu luang per minggu'),
                      TextField(
                        controller: _hours,
                        enabled: !_busy,
                        keyboardType: TextInputType.number,
                        style: lecturerText(14, 22),
                        decoration: _input(
                          'Masukkan jumlah jam',
                          suffix: 'jam/minggu',
                        ),
                      ),
                      _label('Metode kegiatan'),
                      _chips(const {
                        'Daring': 'Daring',
                        'Luring': 'Luring',
                        'Hybrid': 'Hybrid',
                      }, _modes),
                      _label(
                        'Pengalaman',
                        help: 'Opsional · Ceritakan pengalaman yang boleh dilihat dosen.',
                      ),
                      TextField(
                        controller: _experience,
                        enabled: !_busy,
                        maxLines: 4,
                        maxLength: 2000,
                        style: lecturerText(14, 22),
                        decoration: _input(
                          'Contoh: pernah membantu riset atau kegiatan pengabdian.',
                          multiline: true,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
