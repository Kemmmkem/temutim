import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_profile.dart';
import '../services/account_service.dart';
import '../services/profile_repository.dart';
import '../widgets/entry_style.dart' show entryOverlay;
import '../widgets/student_navigation.dart';

const _red = Color(0xFFCE263F),
    _ink = Color(0xFF132238),
    _muted = Color(0xFF657080),
    _surface = Color(0xFFF7F7F8),
    _border = Color(0xFFEEEDEF),
    _pink = Color(0xFFFFF4F6);

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.user,
    this.initialNim = '',
    this.repository,
    this.drafts,
    this.onSaved,
    this.onRestored,
    this.onHome,
    this.editingExisting = false,
    this.onCancel,
  });
  final AccountUser user;
  final String initialNim;
  final ProfileRepository? repository;
  final ProfileDraftStore? drafts;
  final ValueChanged<StudentProfile>? onSaved;
  final void Function(StudentProfile saved, bool hasDraft)? onRestored;
  final VoidCallback? onHome;
  final bool editingExisting;
  final VoidCallback? onCancel;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileRepository _repository =
      widget.repository ??
      SupabaseProfileRepository(client: Supabase.instance.client);
  late final ProfileDraftStore _drafts =
      widget.drafts ?? LocalProfileDraftStore();
  final _experience = TextEditingController();
  final _scroll = ScrollController();
  late String _name = widget.user.name, _nim = widget.initialNim;
  String _program = '';
  final Set<String> _skills = {}, _interests = {};
  Map<String, dynamic>? _certificate, _portfolio;
  PortfolioSelection? _certificateFile, _file;
  bool _busy = false, _picking = false, _edited = false, _loading = true;
  String? _message;
  String? _loadError;
  bool get _hasCertificate => _certificateFile != null || _certificate != null;
  bool get _canSave =>
      _value.isComplete &&
      (!_hasCertificate || _experience.text.trim().isNotEmpty);
  String? get _identityHint => RegExp(r'^\d{5,20}$').hasMatch(_nim)
      ? null
      : 'Lengkapi NIM: ketuk kartu namamu di atas.';
  bool get _readOnly => _busy;
  bool _draftLoaded = false, _loadInFlight = false;
  final Set<String> _dirtyFields = {};
  bool _error = false;
  Timer? _debounce;
  Future<void> _draftQueue = Future.value();
  StudentProfile get _value => StudentProfile(
    fullName: _name,
    nim: _nim,
    programStudyId: _program,
    skillIds: _skills.toList(),
    interestIds: _interests.toList(),
    experience: _experience.text,
    certificate: _certificate,
    portfolio: _portfolio,
    draftFields: _dirtyFields.toList(),
  );
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loadInFlight || _busy) return;
    _loadInFlight = true;
    if (mounted) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      if (!_draftLoaded) {
        try {
          final draft = await _drafts.load(widget.user.uid);
          if (mounted && draft != null) {
            final current = _value;
            setState(() {
              _apply(current.mergeDraftOver(draft));
              _dirtyFields.addAll(draft.effectiveDraftFields);
              _edited = true;
            });
          }
        } catch (_) {
          /* Continue with the server when a local draft cannot be read. */
        }
        _draftLoaded = true;
      }
      if (!mounted) return;
      final saved = await _repository.load(widget.user.uid);
      if (mounted) {
        final base =
            saved ??
            StudentProfile(fullName: widget.user.name, nim: widget.initialNim);
        setState(() => _apply(_value.mergeDraftOver(base)));
        if (saved != null) widget.onRestored?.call(saved, _edited);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _loadError =
              'Data profil belum tersambung. Isian tetap bisa dilengkapi.',
        );
      }
    } finally {
      _loadInFlight = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  void _apply(StudentProfile value) {
    _name = value.fullName.isEmpty ? widget.user.name : value.fullName;
    _nim = value.nim.isEmpty ? widget.initialNim : value.nim;
    _program = programStudies.containsKey(value.programStudyId)
        ? value.programStudyId
        : '';
    _skills
      ..clear()
      ..addAll(value.skillIds.where(profileSkills.containsKey));
    _interests
      ..clear()
      ..addAll(value.interestIds.where(competitionInterests.containsKey));
    _experience.text = value.experience;
    _certificate = value.certificate;
    _portfolio = value.portfolio;
  }

  void _cache(StudentProfile value) {
    _draftQueue = _draftQueue
        .then((_) => _drafts.save(widget.user.uid, value))
        .catchError((Object _) {});
  }

  void _change(Set<String> fields, VoidCallback update) {
    if (_readOnly) return;
    setState(() {
      update();
      _dirtyFields.addAll(fields);
      _edited = true;
      _message = null;
    });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _cache(_value));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (_edited) _cache(_value);
    _experience.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _identity() async {
    if (_readOnly) return;
    final name = TextEditingController(text: _name),
        nim = TextEditingController(text: _nim);
    final form = GlobalKey<FormState>();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Identitas mahasiswa'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Isi nama lengkapmu.' : null,
              ),
              TextFormField(
                controller: nim,
                maxLength: 20,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'NIM'),
                validator: (v) => RegExp(r'^\d{5,20}$').hasMatch(v ?? '')
                    ? null
                    : 'Isi NIM dengan benar.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(context, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (result == true && mounted) {
      _change({'fullName', 'nim'}, () {
        _name = name.text.trim();
        _nim = nim.text;
      });
    }
    // Controllers stay alive until the dialog's reverse animation completes.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    name.dispose();
    nim.dispose();
  }

  Future<void> _pickFile({required bool certificate}) async {
    if (_readOnly || _picking) return;
    FocusScope.of(context).unfocus();
    setState(() => _picking = true);
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (picked == null) return;
      final length = await picked.length();
      if (length == null ||
          length <= 0 ||
          length > PortfolioSelection.maxBytes) {
        throw const ProfileProblem('Pilih file berukuran maksimal 10 MB.');
      }
      // Stop reading as soon as the limit is crossed, even if a provider reports a wrong size.
      final bytes = BytesBuilder(copy: false);
      var count = 0;
      await for (final chunk in picked.readAsByteStream()) {
        count += chunk.length;
        if (count > PortfolioSelection.maxBytes) {
          throw const ProfileProblem('Pilih file berukuran maksimal 10 MB.');
        }
        bytes.add(chunk);
      }
      final file = PortfolioSelection.checked(picked.name, bytes.takeBytes());
      if (mounted) {
        _change({}, () {
          if (certificate) {
            _certificateFile = file;
          } else {
            _file = file;
          }
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _message = error is ProfileProblem
              ? error.message
              : 'File belum dapat dibuka. Coba pilih kembali.';
          _error = true;
        });
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (_busy || _picking || _loading || !_canSave) {
      return;
    }
    FocusScope.of(context).unfocus();
    _debounce?.cancel();
    setState(() {
      _busy = true;
      _message = null;
    });
    StudentProfile? acknowledged;
    try {
      final result = await _repository.save(
        widget.user,
        _value,
        _file,
        _certificateFile,
      );
      if (!mounted) return;
      setState(() {
        _apply(result);
        _loadError = null;
        _certificateFile = null;
        _file = null;
        _error = false;
        _message = 'Profil berhasil disimpan.';
        _edited = false;
        _dirtyFields.clear();
      });
      _draftQueue = _draftQueue.then((_) => _drafts.clear(widget.user.uid));
      try {
        await _draftQueue;
      } catch (_) {
        _draftQueue = Future.value();
        throw const ProfileProblem(
          'Profil tersimpan. Coba Simpan profil lagi untuk menyelesaikan draf.',
        );
      }
      acknowledged = result;
    } catch (error) {
      if (mounted) {
        setState(() {
          _message = profileError(error);
          _error = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted && acknowledged != null) widget.onSaved?.call(acknowledged);
  }

  TextStyle _text(
    double size,
    double line,
    double s, {
    Color color = _ink,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontSize: size * s,
    height: line / size,
    color: color,
    fontWeight: weight,
  );
  Widget _icon(String name, double size, {Color? color}) => Image.asset(
    'assets/temutim/profile-$name.png',
    width: size,
    height: size,
    color: color,
    excludeFromSemantics: true,
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy && !_picking && !widget.editingExisting,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && !_busy && !_picking && widget.editingExisting) {
        widget.onCancel?.call();
      }
    },
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: entryOverlay,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (_, constraints) {
            final s = constraints.maxWidth / 390;
            final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
            final bottom = keyboard
                ? 0.0
                : math.max(34 * s, MediaQuery.viewPaddingOf(context).bottom);
            final footer = 76 * s + (keyboard ? 0 : 76 * s) + bottom;
            final contentTop = math.max(
              118 * s,
              MediaQuery.viewPaddingOf(context).top + 74 * s,
            );
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: contentTop + 32 * s,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF781D32), _red, Color(0xFFED8294)],
                        stops: [0, .65, 1],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: contentTop - 56 * s,
                  height: 38 * s,
                  child: Center(
                    child: MediaQuery.withNoTextScaling(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/temutim/brand-mark.png',
                            width: 26 * s,
                            height: 26 * s,
                            excludeFromSemantics: true,
                          ),
                          SizedBox(width: 8 * s),
                          Text(
                            'TemuTim',
                            style: _text(22, 30, s, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (widget.editingExisting)
                  Positioned(
                    left: 24 * s,
                    top: contentTop - 56 * s,
                    child: IconButton(
                      tooltip: 'Kembali ke profil',
                      onPressed: _busy || _picking ? null : widget.onCancel,
                      icon: Image.asset(
                        'assets/temutim/detail-back.png',
                        width: 20 * s,
                        height: 20 * s,
                        color: Colors.white,
                      ),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: contentTop,
                  bottom: footer,
                  child: Container(
                    key: const ValueKey('profile-panel'),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(32 * s),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SingleChildScrollView(
                      key: const ValueKey('profile-scroll'),
                      controller: _scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(
                        24 * s,
                        32 * s,
                        24 * s,
                        24 * s,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            widget.editingExisting
                                ? 'Edit profil'
                                : 'Lengkapi profil',
                            style: _text(
                              28,
                              36,
                              s,
                              weight: FontWeight.w600,
                            ).copyWith(letterSpacing: -.8 * s),
                          ),
                          SizedBox(height: 8 * s),
                          Text(
                            widget.editingExisting
                                ? 'Perbarui skill, minat lomba, dan portofolio yang ingin kamu tampilkan.'
                                : 'Skill dan minatmu membantu tim\nmenemukan anggota yang sesuai.',
                            style: _text(14, 22, s, color: _muted),
                          ),
                          SizedBox(height: 16 * s),
                          Material(
                            color: _surface,
                            borderRadius: BorderRadius.circular(16 * s),
                            child: InkWell(
                              onTap: _busy ? null : _identity,
                              borderRadius: BorderRadius.circular(16 * s),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12 * s,
                                  vertical: 12 * s,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40 * s,
                                      height: 40 * s,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        color: _pink,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        _name.trim().isEmpty
                                            ? '?'
                                            : _name
                                                  .trim()
                                                  .characters
                                                  .first
                                                  .toUpperCase(),
                                        style: _text(14, 22, s, color: _red),
                                      ),
                                    ),
                                    SizedBox(width: 12 * s),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _name.isEmpty
                                                ? 'Lengkapi nama'
                                                : _name,
                                            style: _text(
                                              14,
                                              22,
                                              s,
                                              weight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            _nim.isEmpty
                                                ? 'Ketuk untuk melengkapi NIM'
                                                : 'NIM $_nim',
                                            style: _text(
                                              12,
                                              18,
                                              s,
                                              color: _muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 20 * s),
                          Text(
                            'Program studi',
                            style: _text(13, 20, s, weight: FontWeight.w600),
                          ),
                          SizedBox(height: 8 * s),
                          Semantics(
                            key: const ValueKey('profile-program'),
                            label: 'Pilih program studi',
                            child: DropdownButtonFormField<String>(
                              key: ValueKey(
                                'profile-program-dropdown-$_program',
                              ),
                              initialValue: _program.isEmpty ? null : _program,
                              isExpanded: true,
                              menuMaxHeight: 300 * s,
                              borderRadius: BorderRadius.circular(18 * s),
                              dropdownColor: Colors.white,
                              icon: _icon('chevron', 20 * s),
                              hint: Text(
                                'Pilih program studi',
                                style: _text(
                                  14,
                                  20,
                                  s,
                                  color: const Color(0xFF858992),
                                ),
                              ),
                              items: [
                                for (final option in programStudies.entries)
                                  DropdownMenuItem<String>(
                                    value: option.key,
                                    child: Text(
                                      option.value,
                                      style: _text(14, 20, s),
                                    ),
                                  ),
                              ],
                              onChanged: _readOnly
                                  ? null
                                  : (value) {
                                      if (value != null) {
                                        _change({
                                          'programStudyId',
                                        }, () => _program = value);
                                      }
                                    },
                              style: _text(14, 20, s),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: _surface,
                                contentPadding: EdgeInsets.fromLTRB(
                                  20 * s,
                                  17 * s,
                                  16 * s,
                                  17 * s,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(28 * s),
                                  borderSide: const BorderSide(color: _border),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(28 * s),
                                  borderSide: const BorderSide(color: _border),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(28 * s),
                                  borderSide: const BorderSide(color: _red),
                                ),
                                disabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(28 * s),
                                  borderSide: const BorderSide(color: _border),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 20 * s),
                          _skillChoices(s),
                          SizedBox(height: 20 * s),
                          _choices(
                            'Minat lomba',
                            'Pilih maksimal 4',
                            competitionInterests,
                            _interests,
                            2,
                            4,
                            s,
                          ),
                          SizedBox(height: 20 * s),
                          Text(
                            'Pengalaman · opsional',
                            style: _text(13, 20, s, weight: FontWeight.w600),
                          ),
                          SizedBox(height: 8 * s),
                          TextField(
                            key: const ValueKey('profile-experience'),
                            controller: _experience,
                            enabled: !_readOnly,
                            minLines: 3,
                            maxLines: 6,
                            maxLength: 2000,
                            keyboardType: TextInputType.multiline,
                            onChanged: (_) => _change({'experience'}, () {}),
                            style: _text(14, 20, s),
                            decoration: InputDecoration(
                              hintText: 'Ceritakan pengalaman lomba\natau kontribusi dalam tim.',
                              hintStyle: _text(
                                14,
                                20,
                                s,
                                color: const Color(0xFF858992),
                              ),
                              counterText: '',
                              filled: true,
                              fillColor: _surface,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 16 * s,
                                vertical: 18 * s,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16 * s),
                                borderSide: const BorderSide(color: _border),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16 * s),
                                borderSide: const BorderSide(color: _border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16 * s),
                                borderSide: const BorderSide(color: _red),
                              ),
                            ),
                          ),
                          SizedBox(height: 12 * s),
                          Text(
                            'Lengkapi prodi, skill, dan minat lombamu.\nPengalaman dan portofolio bisa ditambahkan nanti.',
                            style: _text(12, 18, s, color: _muted),
                          ),
                          if (_experience.text.trim().isNotEmpty ||
                              _certificateFile != null ||
                              _certificate != null) ...[
                            SizedBox(height: 20 * s),
                            Text(
                              'Bukti pengalaman · opsional',
                              style: _text(13, 20, s, weight: FontWeight.w600),
                            ),
                            SizedBox(height: 4 * s),
                            Text(
                              'Sertifikat harus sesuai dengan pengalaman yang ditulis.',
                              style: _text(12, 18, s, color: _muted),
                            ),
                            SizedBox(height: 8 * s),
                            if (_certificateFile == null &&
                                _certificate == null)
                              _upload(
                                s,
                                key: const ValueKey(
                                  'profile-certificate-upload',
                                ),
                                label: 'Unggah sertifikat',
                                onTap: () => _pickFile(certificate: true),
                              )
                            else
                              _attachment(
                                s,
                                file: _certificateFile,
                                metadata: _certificate,
                                fallbackName: 'Sertifikat',
                                removeTooltip: 'Hapus sertifikat',
                                onRemove: () => _change({'certificate'}, () {
                                  _certificateFile = null;
                                  _certificate = null;
                                }),
                              ),
                            if (_experience.text.trim().isEmpty) ...[
                              SizedBox(height: 8 * s),
                              Text(
                                'Isi kembali pengalaman atau hapus sertifikat sebelum menyimpan.',
                                style: _text(12, 18, s, color: _red),
                              ),
                            ],
                          ],
                          SizedBox(height: 20 * s),
                          Text(
                            'Portofolio · opsional',
                            style: _text(13, 20, s, weight: FontWeight.w600),
                          ),
                          SizedBox(height: 8 * s),
                          if (_file == null && _portfolio == null)
                            _upload(
                              s,
                              key: const ValueKey('profile-portfolio-upload'),
                              label: 'Unggah file',
                              onTap: () => _pickFile(certificate: false),
                            )
                          else
                            _attachment(
                              s,
                              file: _file,
                              metadata: _portfolio,
                              fallbackName: 'Portofolio',
                              removeTooltip: 'Hapus portofolio',
                              onRemove: () => _change({'portfolio'}, () {
                                _file = null;
                                _portfolio = null;
                              }),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: contentTop - 28 * s,
                  right: 24 * s,
                  child: IgnorePointer(
                    child: Container(
                      key: const ValueKey('profile-mascot'),
                      width: 64 * s,
                      height: 64 * s,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCF4F6),
                        borderRadius: BorderRadius.circular(22 * s),
                        border: Border.all(color: Colors.white, width: 4 * s),
                      ),
                      child: Image.asset(
                        'assets/temutim/robot.png',
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_loadError != null && _message == null)
                        Container(
                          color: Colors.white,
                          padding: EdgeInsets.symmetric(horizontal: 24 * s),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _loadError!,
                                  style: _text(12, 18, s, color: _red),
                                ),
                              ),
                              TextButton(
                                onPressed: _loading || _busy ? null : _load,
                                child: const Text('Muat ulang'),
                              ),
                            ],
                          ),
                        ),
                      if (_message != null || _identityHint != null)
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.fromLTRB(
                            24 * s,
                            8 * s,
                            24 * s,
                            8 * s,
                          ),
                          color: Colors.white,
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _message ?? _identityHint!,
                              style: _text(
                                12,
                                18,
                                s,
                                color: _error ? _red : _muted,
                              ),
                            ),
                          ),
                        ),
                      Container(
                        height: 76 * s,
                        padding: EdgeInsets.symmetric(
                          horizontal: 24 * s,
                          vertical: 10 * s,
                        ),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(top: BorderSide(color: _border)),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28 * s),
                            gradient:
                                !_busy && !_loading && !_picking && _canSave
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFFB91C37),
                                      _red,
                                      Color(0xFFE34962),
                                    ],
                                    stops: [0, .45, 1],
                                  )
                                : null,
                          ),
                          child: FilledButton(
                            key: const ValueKey('profile-save'),
                            onPressed:
                                _busy || _loading || _picking || !_canSave
                                ? null
                                : _save,
                            style: FilledButton.styleFrom(
                              minimumSize: Size(double.infinity, 56 * s),
                              padding: EdgeInsets.zero,
                              backgroundColor: Colors.transparent,
                              disabledBackgroundColor: _surface,
                              foregroundColor: Colors.white,
                              disabledForegroundColor: _muted,
                              shape: const StadiumBorder(),
                              textStyle: _text(
                                16,
                                24,
                                s,
                                weight: FontWeight.w600,
                              ),
                            ),
                            child: Text(_busy ? 'Menyimpan…' : 'Simpan profil'),
                          ),
                        ),
                      ),
                      if (!keyboard) _navigation(s),
                      SizedBox(height: bottom),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
  Widget _choices(
    String title,
    String helper,
    Map<String, String> options,
    Set<String> selected,
    int columns,
    int maxSelections,
    double s,
  ) {
    final entries = options.entries.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: _text(13, 20, s, weight: FontWeight.w600)),
        SizedBox(height: 6 * s),
        Text(
          '$helper · Terpilih ${selected.length}/$maxSelections',
          style: _text(12, 18, s, color: _muted),
        ),
        SizedBox(height: 8 * s),
        for (var row = 0; row < (entries.length / columns).ceil(); row++) ...[
          if (row > 0) SizedBox(height: 8 * s),
          Row(
            children: [
              for (var col = 0; col < columns; col++) ...[
                if (col > 0) SizedBox(width: 8 * s),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final index = row * columns + col;
                      if (index >= entries.length) return const SizedBox();
                      final option = entries[index];
                      return _choiceChip(
                        option.key,
                        option.value,
                        selected,
                        'interestIds',
                        maxSelections,
                        s,
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _skillChoices(double s) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Skill yang kamu punya',
        style: _text(13, 20, s, weight: FontWeight.w600),
      ),
      SizedBox(height: 6 * s),
      Text(
        'Pilih maksimal 6 · Terpilih ${_skills.length}/6',
        style: _text(12, 18, s, color: _muted),
      ),
      SizedBox(height: 12 * s),
      LayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.maxWidth - 8 * s) / 2;
          return Wrap(
            spacing: 8 * s,
            runSpacing: 8 * s,
            children: [
              for (final skill in profileSkills.entries)
                SizedBox(
                  width: width,
                  child: _choiceChip(
                    skill.key,
                    skill.value,
                    _skills,
                    'skillIds',
                    6,
                    s,
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );

  Widget _choiceChip(
    String id,
    String label,
    Set<String> selected,
    String field,
    int maxSelections,
    double s,
  ) {
    final active = selected.contains(id);
    final locked = !active && selected.length >= maxSelections;
    return Semantics(
      button: true,
      selected: active,
      enabled: !_busy && !locked,
      child: Material(
        color: active ? _pink : _surface,
        shape: StadiumBorder(side: BorderSide(color: active ? _red : _border)),
        child: InkWell(
          onTap: _busy || locked
              ? null
              : () => _change({field}, () {
                  selected.contains(id)
                      ? selected.remove(id)
                      : selected.add(id);
                }),
          customBorder: const StadiumBorder(),
          child: Container(
            constraints: BoxConstraints(minHeight: 36 * s),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 8 * s),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: _text(
                12,
                18,
                s,
                color: active
                    ? _red
                    : locked
                    ? _muted.withValues(alpha: .45)
                    : _muted,
                weight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _upload(
    double s, {
    required Key key,
    required String label,
    required VoidCallback onTap,
  }) => CustomPaint(
    key: key,
    foregroundPainter: _DashedOutline(16 * s),
    child: Material(
      color: _pink,
      borderRadius: BorderRadius.circular(16 * s),
      child: InkWell(
        onTap: _busy || _picking ? null : onTap,
        borderRadius: BorderRadius.circular(16 * s),
        child: Container(
          constraints: BoxConstraints(minHeight: 112 * s),
          padding: EdgeInsets.symmetric(vertical: 16 * s, horizontal: 12 * s),
          child: Column(
            children: [
              _icon('upload', 20 * s),
              SizedBox(height: 8 * s),
              Text(
                _picking ? 'Membuka file…' : label,
                style: _text(14, 20, s, color: _red, weight: FontWeight.w600),
              ),
              SizedBox(height: 4 * s),
              Text(
                'PDF, JPG, PNG · Maks. 10 MB',
                style: _text(12, 18, s, color: _muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  Widget _attachment(
    double s, {
    required PortfolioSelection? file,
    required Map<String, dynamic>? metadata,
    required String fallbackName,
    required String removeTooltip,
    required VoidCallback onRemove,
  }) {
    final name = file?.name ?? metadata?['name'] as String? ?? fallbackName;
    return Container(
      padding: EdgeInsets.fromLTRB(16 * s, 12 * s, 4 * s, 12 * s),
      decoration: BoxDecoration(
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(16 * s),
      ),
      child: Row(
        children: [
          _icon('file', 20 * s),
          SizedBox(width: 12 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _text(14, 20, s, weight: FontWeight.w600),
                ),
                Text(
                  file != null ? 'Siap diunggah saat simpan' : 'File tersimpan',
                  style: _text(12, 18, s, color: _muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: removeTooltip,
            onPressed: _busy ? null : onRemove,
            icon: _icon('trash', 20 * s),
          ),
        ],
      ),
    );
  }

  Widget _navigation(double s) => widget.onHome != null
      ? StudentNavigation(
          selected: 'Profil',
          scale: s,
          enabledTabs: _busy || _picking
              ? const {'Profil'}
              : const {'Beranda', 'Profil'},
          onSelected: (tab) {
            if (tab == 'Beranda' && !_busy) widget.onHome!();
          },
        )
      : Container(
          key: const ValueKey('profile-navigation'),
          height: 76 * s,
          padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 6 * s),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: _border)),
          ),
          child: Row(
            children: [
              for (final tab in [
                ('Beranda', 'house'),
                ('Lomba', 'trophy'),
                ('Tim', 'users'),
                ('Profil', 'userround'),
              ])
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: tab.$1 == 'Profil',
                    enabled: tab.$1 == 'Profil',
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 32 * s,
                          height: 30 * s,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: tab.$1 == 'Profil' ? _pink : null,
                            borderRadius: BorderRadius.circular(12 * s),
                          ),
                          child: _icon(
                            tab.$2,
                            22 * s,
                            color: tab.$1 == 'Profil' ? _red : _muted,
                          ),
                        ),
                        SizedBox(height: 6 * s),
                        Text(
                          tab.$1,
                          style: _text(
                            11,
                            16,
                            s,
                            color: tab.$1 == 'Profil' ? _red : _muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
}

class _DashedOutline extends CustomPainter {
  _DashedOutline(this.radius);
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    final paint = Paint()
      ..color = _red
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (final metric in path.computeMetrics()) {
      for (double start = 0; start < metric.length; start += 9) {
        canvas.drawPath(
          metric.extractPath(start, math.min(start + 5, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline oldDelegate) =>
      oldDelegate.radius != radius;
}
