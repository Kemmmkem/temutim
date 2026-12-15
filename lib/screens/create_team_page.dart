import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/competition_preview.dart';
import '../models/competition_detail_data.dart';
import '../models/team_need.dart';
import '../services/team_repository.dart';
import '../widgets/student_navigation.dart';
import 'candidate_recommendations_page.dart';

class CreateTeamPage extends StatefulWidget {
  const CreateTeamPage({super.key, required this.competition, this.teams});
  final CompetitionPreview competition;
  final TeamWorkspace? teams;
  @override
  State<CreateTeamPage> createState() => _CreateTeamPageState();
}

class _CreateTeamPageState extends State<CreateTeamPage> {
  final _name = TextEditingController(), _skillSearch = TextEditingController();
  final _scroll = ScrollController();
  late final options = teamOptionsFor(
    competitionId: widget.competition.id,
    category: widget.competition.category,
  );
  late String _role = options.roles.first;
  late int _additional = options.min - 1;
  late Set<String> _skills = options.skills.skip(1).toSet();
  late List<Set<String>> _memberSkills = List.generate(
    options.min - 1,
    (index) => index == 0 ? options.skills.skip(1).toSet() : <String>{},
  );
  int _selectedMember = 0;
  int _revision = 0;
  bool _saving = false,
      _loading = false,
      _openingRole = false,
      _previewing = false;
  final _edited = <String>{};
  String? _error, _skillError;
  List<String> get _visibleSkills {
    final query = _skillSearch.text.trim().toLowerCase();
    return [
      ...options.skills,
      ...teamSkillCatalog.where((skill) => !options.skills.contains(skill)),
    ].where((skill) => skill.toLowerCase().contains(query)).toList();
  }

  double _skillWidth(String skill) {
    final index = options.skills.indexOf(skill);
    return index < 0 ? 66 : options.widths[index];
  }

  void _toggleSkill(String skill) {
    _change('skills', () {
      _skillError = null;
      final selected = _memberSkills[_selectedMember];
      if (!selected.contains(skill) && selected.length >= maxTeamSkills) {
        _skillError = 'Pilih maksimal 10 skill untuk anggota ini.';
        return;
      }
      if (!selected.add(skill)) selected.remove(skill);
      _skills = _memberSkills.expand((items) => items).toSet();
    });
  }

  TeamNeed get _need => TeamNeed(
    competitionId: widget.competition.id,
    competitionCategory: widget.competition.category,
    name: _name.text,
    role: _role,
    additionalMembers: _additional,
    skills: teamSkillCatalog.where(_skills.contains).toList(),
    memberSkills: {
      for (var i = 0; i < _memberSkills.length; i++)
        'Anggota ${i + 1}': teamSkillCatalog
            .where(_memberSkills[i].contains)
            .toList(),
    },
    revision: _revision,
  );
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _restore(force: true);
    });
  }

  Future<void> _restore({bool force = false}) async {
    final teams = widget.teams;
    if (teams == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    await teams.load(refresh: force || teams.error != null);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = teams.error;
      final saved = teams.items
          .where((n) => n.competitionId == widget.competition.id)
          .firstOrNull;
      if (saved != null) {
        if (!_edited.contains('name')) _name.text = saved.name;
        if (!_edited.contains('role')) _role = saved.role;
        if (!_edited.contains('members')) {
          _additional = saved.additionalMembers;
          _memberSkills = List.generate(
            _additional,
            (i) => (saved.memberSkills['Anggota ${i + 1}'] ?? saved.skills)
                .toSet(),
          );
          _selectedMember = 0;
        }
        if (!_edited.contains('skills')) {
          _skills = _memberSkills.expand((member) => member).toSet();
        }
        _revision = saved.revision;
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _skillSearch.dispose();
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
  void _change(String field, VoidCallback change) => setState(() {
    change();
    _edited.add(field);
    _error = null;
  });
  Future<void> _chooseRole(double s) async {
    if (_openingRole || _saving) return;
    _openingRole = true;
    FocusScope.of(context).unfocus();
    try {
      final selected = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: Colors.white,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.all(16 * s),
                  child: Text(
                    'Peran kamu',
                    style: _text(18, 24, s, weight: FontWeight.w600),
                  ),
                ),
                for (final role in options.roles)
                  ListTile(
                    title: Text(role, style: _text(14, 22, s)),
                    trailing: role == _role
                        ? Image.asset(
                            'assets/temutim/detail-check.png',
                            width: 20 * s,
                            height: 20 * s,
                            color: homeRed,
                          )
                        : null,
                    onTap: () => Navigator.pop(ctx, role),
                  ),
                SizedBox(height: 12 * s),
              ],
            ),
          ),
        ),
      );
      if (mounted && selected != null) _change('role', () => _role = selected);
    } finally {
      _openingRole = false;
    }
  }

  Future<void> _preview(TeamNeed saved) async {
    if (_previewing) return;
    _previewing = true;
    try {
      final destination = await Navigator.push<RecommendationDestination>(
        context,
        MaterialPageRoute(
          builder: (_) => CandidateRecommendationsPage(
            need: saved,
            invitationSession: widget.teams?.invitationPreview,
            teams: widget.teams,
            liveCandidates: widget.teams?.repository is SupabaseTeamRepository,
          ),
        ),
      );
      if (mounted && destination?.tab != null) {
        Navigator.pop(context, destination!.tab);
      }
      // Back and Ubah kebutuhan retain this exact form and draft.
    } finally {
      _previewing = false;
    }
  }

  Future<void> _save() async {
    if (_saving || _loading) return;
    final missingMember = _memberSkills.indexWhere((skills) => skills.isEmpty);
    if (missingMember >= 0) {
      setState(() {
        _selectedMember = missingMember;
        _skillError =
            'Pilih minimal 1 skill untuk Anggota ${missingMember + 1}.';
        _error = null;
      });
      return;
    }
    if (!_need.isValid) {
      final incomplete = _memberSkills.indexWhere(
        (member) =>
            member.isEmpty ||
            member.length > maxTeamSkills ||
            member.any((skill) => !teamSkillCatalog.contains(skill)),
      );
      setState(() {
        if (incomplete >= 0) {
          _selectedMember = incomplete;
          _skillError =
              'Pilih minimal 1 skill yang valid untuk Anggota ${incomplete + 1}.';
          _error = null;
        } else {
          _error =
              'Periksa nama tim, peran, dan jumlah anggota yang dibutuhkan.';
        }
      });
      return;
    }
    FocusScope.of(context).unfocus();
    final teams = widget.teams;
    if (teams == null) {
      setState(
        () => _error = 'Masuk terlebih dahulu untuk menyimpan kebutuhan tim.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await teams.save(_need);
      if (!mounted) return;
      setState(() {
        _revision = saved.revision;
        _edited.clear();
        _saving = false;
      });
      final viewTeam = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: Colors.white,
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Kebutuhan tim siap',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: homeInk,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup konfirmasi',
                        onPressed: () => Navigator.pop(ctx),
                        icon: Image.asset(
                          'assets/temutim/detail-close.png',
                          width: 20,
                          height: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    saved.name,
                    style: const TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(widget.competition.name),
                  const SizedBox(height: 16),
                  const Text(
                    'Kebutuhan timmu sudah tersimpan. Kamu tetap menentukan anggota yang akan diundang.',
                    style: TextStyle(height: 22 / 14),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada undangan dikirim.',
                    style: TextStyle(fontSize: 12, color: homeMuted),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, 'recommendations'),
                    style: FilledButton.styleFrom(
                      backgroundColor: homeRed,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    child: const Text('Lihat rekomendasi'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, 'team'),
                    child: const Text('Lihat timmu'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Kembali ke kebutuhan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (mounted && viewTeam == 'team') Navigator.pop(context, 'Tim');
      if (mounted && viewTeam == 'recommendations') await _preview(saved);
    } on TeamProblem catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error =
              'Gagal menyimpan kebutuhan tim (${error.runtimeType}). Periksa konfigurasi database. Isianmu tetap ada.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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
    child: PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final s = constraints.maxWidth / 390;
            final top = math.max(44 * s, MediaQuery.viewPaddingOf(context).top);
            final bottom = MediaQuery.viewInsetsOf(context).bottom > 0
                ? 0.0
                : math.max(34 * s, MediaQuery.viewPaddingOf(context).bottom);
            final valid = _need.isValid && !_saving && !_loading;
            return Column(
              children: [
                SizedBox(height: top),
                Container(
                  constraints: BoxConstraints(minHeight: 64 * s),
                  padding: EdgeInsets.symmetric(horizontal: 16 * s),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali ke Detail Lomba',
                        constraints: BoxConstraints.tightFor(
                          width: 44 * s,
                          height: 44 * s,
                        ),
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        icon: Image.asset(
                          'assets/temutim/detail-back.png',
                          width: 20 * s,
                          height: 20 * s,
                          color: homeInk,
                        ),
                      ),
                      SizedBox(width: 8 * s),
                      Expanded(
                        child: Text(
                          'Bentuk tim',
                          style: _text(16, 24, s, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    key: const ValueKey('team-form-scroll'),
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(24 * s, 8 * s, 24 * s, 24 * s),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Bangun timmu.',
                          style: _text(
                            28,
                            36,
                            s,
                            weight: FontWeight.w700,
                          ).copyWith(fontFamily: 'Inter'),
                        ),
                        SizedBox(height: 8 * s),
                        Text(
                          'Mulai dari kontribusimu dan\nanggota yang masih dibutuhkan.',
                          style: _text(14, 22, s, color: homeMuted),
                        ),
                        SizedBox(height: 20 * s),
                        Container(
                          constraints: BoxConstraints(minHeight: 86 * s),
                          padding: EdgeInsets.all(16 * s),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20 * s),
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
                          child: Row(
                            children: [
                              studentIcon(
                                'trophy',
                                24 * s,
                                color: Colors.white,
                              ),
                              SizedBox(width: 12 * s),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.competition.name,
                                      style: _text(
                                        16,
                                        24,
                                        s,
                                        color: Colors.white,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(height: 4 * s),
                                    Text(
                                      '${widget.competition.teamSize} · Data contoh',
                                      style: _text(
                                        12,
                                        18,
                                        s,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 24 * s),
                        Text(
                          'Nama tim',
                          style: _text(13, 20, s, weight: FontWeight.w600),
                        ),
                        SizedBox(height: 8 * s),
                        TextField(
                          key: const ValueKey('team-name'),
                          controller: _name,
                          enabled: !_saving,
                          maxLength: 60,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          style: _text(14, 22, s),
                          onChanged: (_) => _change('name', () {}),
                          onSubmitted: (_) => FocusScope.of(context).unfocus(),
                          decoration: InputDecoration(
                            hintText: 'Nama tim kamu',
                            hintStyle: _text(14, 22, s, color: homeMuted),
                            counterText: '',
                            filled: true,
                            fillColor: homeSurface,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16 * s,
                              vertical: 17 * s,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16 * s),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16 * s),
                              borderSide: const BorderSide(color: homeRed),
                            ),
                          ),
                        ),
                        SizedBox(height: 8 * s),
                        Text(
                          'Gunakan nama yang mudah dikenali.',
                          style: _text(12, 18, s, color: homeMuted),
                        ),
                        SizedBox(height: 20 * s),
                        Text(
                          'Peran kamu',
                          style: _text(13, 20, s, weight: FontWeight.w600),
                        ),
                        SizedBox(height: 8 * s),
                        Material(
                          color: homeSurface,
                          borderRadius: BorderRadius.circular(16 * s),
                          child: InkWell(
                            key: const ValueKey('team-role'),
                            onTap: _saving ? null : () => _chooseRole(s),
                            borderRadius: BorderRadius.circular(16 * s),
                            child: Container(
                              constraints: BoxConstraints(minHeight: 56 * s),
                              padding: EdgeInsets.all(16 * s),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(_role, style: _text(14, 22, s)),
                                  ),
                                  SizedBox(width: 8 * s),
                                  Image.asset(
                                    'assets/temutim/profile-chevron.png',
                                    width: 20 * s,
                                    height: 20 * s,
                                    color: homeMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 8 * s),
                        Text(
                          'Pilih kontribusi utamamu dalam tim.',
                          style: _text(12, 18, s, color: homeMuted),
                        ),
                        SizedBox(height: 20 * s),
                        Text(
                          'Masih membutuhkan',
                          style: _text(13, 20, s, weight: FontWeight.w600),
                        ),
                        SizedBox(height: 8 * s),
                        Container(
                          constraints: BoxConstraints(minHeight: 56 * s),
                          padding: EdgeInsets.symmetric(horizontal: 8 * s),
                          decoration: BoxDecoration(
                            color: homeSurface,
                            borderRadius: BorderRadius.circular(16 * s),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: 'Kurangi anggota',
                                onPressed:
                                    !_saving && _additional > options.min - 1
                                    ? () => _change('members', () {
                                        _additional--;
                                        _memberSkills.removeLast();
                                        _selectedMember = _selectedMember.clamp(
                                          0,
                                          _additional - 1,
                                        );
                                        _skills = _memberSkills
                                            .expand((member) => member)
                                            .toSet();
                                      })
                                    : null,
                                icon: Image.asset(
                                  'assets/temutim/team-minus.png',
                                  width: 18 * s,
                                  height: 18 * s,
                                  color:
                                      !_saving && _additional > options.min - 1
                                      ? homeRed
                                      : homeMuted.withValues(alpha: .3),
                                ),
                                color: homeRed,
                              ),
                              Expanded(
                                child: Text(
                                  '$_additional anggota',
                                  textAlign: TextAlign.center,
                                  style: _text(
                                    16,
                                    24,
                                    s,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Tambah anggota',
                                onPressed:
                                    !_saving && _additional < options.max - 1
                                    ? () => _change('members', () {
                                        _additional++;
                                        _memberSkills.add(<String>{});
                                      })
                                    : null,
                                icon: Image.asset(
                                  'assets/temutim/team-plus.png',
                                  width: 18 * s,
                                  height: 18 * s,
                                  color:
                                      !_saving && _additional < options.max - 1
                                      ? homeRed
                                      : homeMuted.withValues(alpha: .3),
                                ),
                                color: homeRed,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 8 * s),
                        Text(
                          'Kamu dihitung sebagai anggota pertama.\nTotal tim: ${widget.competition.teamSize}.',
                          style: _text(12, 18, s, color: homeMuted),
                        ),
                        SizedBox(height: 20 * s),
                        Text(
                          'Skill anggota yang dicari',
                          style: _text(13, 20, s, weight: FontWeight.w600),
                        ),
                        SizedBox(height: 8 * s),
                        Text(
                          'Pilih anggota, lalu tentukan skill yang dibutuhkan khusus untuk orang tersebut.',
                          style: _text(12, 18, s, color: homeMuted),
                        ),
                        SizedBox(height: 8 * s),
                        Wrap(
                          spacing: 8 * s,
                          runSpacing: 8 * s,
                          children: [
                            for (var i = 0; i < _additional; i++)
                              ChoiceChip(
                                key: ValueKey('team-member-tab-$i'),
                                label: Text('Anggota ${i + 1}'),
                                selected: _selectedMember == i,
                                onSelected: _saving
                                    ? null
                                    : (_) => setState(() {
                                        _selectedMember = i;
                                        _skillError = null;
                                      }),
                                selectedColor: homePink,
                                labelStyle: _text(
                                  12,
                                  18,
                                  s,
                                  color: _selectedMember == i
                                      ? homeRed
                                      : homeMuted,
                                  weight: FontWeight.w600,
                                ),
                                side: BorderSide(
                                  color: _selectedMember == i
                                      ? homeRed
                                      : homeBorder,
                                ),
                              ),
                          ],
                        ),
                        SizedBox(height: 8 * s),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(12 * s),
                          decoration: BoxDecoration(
                            color: homePink,
                            borderRadius: BorderRadius.circular(14 * s),
                          ),
                          child: Text(
                            'Skill berikut hanya untuk Anggota ${_selectedMember + 1}. Pilih tab anggota lain untuk mengatur skill mereka.',
                            style: _text(12, 18, s, color: homeInk),
                          ),
                        ),
                        SizedBox(height: 8 * s),
                        TextField(
                          key: const ValueKey('team-skill-search'),
                          controller: _skillSearch,
                          enabled: !_saving,
                          maxLength: 60,
                          textInputAction: TextInputAction.search,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => FocusScope.of(context).unfocus(),
                          style: _text(14, 22, s),
                          decoration: InputDecoration(
                            hintText: 'Cari skill',
                            counterText: '',
                            hintStyle: _text(14, 22, s, color: homeMuted),
                            filled: true,
                            fillColor: homeSurface,
                            prefixIcon: Padding(
                              padding: EdgeInsets.all(12 * s),
                              child: Image.asset(
                                'assets/temutim/explore-search.png',
                                width: 20 * s,
                                height: 20 * s,
                                color: homeMuted,
                              ),
                            ),
                            suffixIcon: _skillSearch.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Hapus pencarian skill',
                                    onPressed: _saving
                                        ? null
                                        : () => setState(
                                            () => _skillSearch.clear(),
                                          ),
                                    icon: Image.asset(
                                      'assets/temutim/detail-close.png',
                                      width: 18 * s,
                                      height: 18 * s,
                                      color: homeMuted,
                                    ),
                                  ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12 * s,
                              vertical: 11 * s,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16 * s),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16 * s),
                              borderSide: const BorderSide(color: homeRed),
                            ),
                          ),
                        ),
                        SizedBox(height: 8 * s),
                        Text(
                          '${_memberSkills[_selectedMember].length}/$maxTeamSkills skill Anggota ${_selectedMember + 1}',
                          style: _text(12, 18, s, color: homeMuted),
                        ),
                        if (_skillError != null) ...[
                          SizedBox(height: 4 * s),
                          Text(
                            _skillError!,
                            style: _text(12, 18, s, color: homeRed),
                          ),
                        ],
                        SizedBox(height: 8 * s),
                        if (_visibleSkills.isEmpty)
                          Text(
                            'Skill tidak ditemukan. Coba kata lain.',
                            style: _text(12, 18, s, color: homeMuted),
                          ),
                        Wrap(
                          spacing: 8 * s,
                          runSpacing: 8 * s,
                          children: [
                            for (final skill in _visibleSkills)
                              Semantics(
                                selected: _memberSkills[_selectedMember]
                                    .contains(skill),
                                button: true,
                                child: Material(
                                  color:
                                      _memberSkills[_selectedMember].contains(
                                        skill,
                                      )
                                      ? homePink
                                      : homeSurface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18 * s),
                                    side: BorderSide(
                                      color:
                                          _memberSkills[_selectedMember]
                                              .contains(skill)
                                          ? homeRed
                                          : homeBorder,
                                    ),
                                  ),
                                  child: InkWell(
                                    key: ValueKey('team-skill-$skill'),
                                    onTap: _saving
                                        ? null
                                        : () => _toggleSkill(skill),
                                    borderRadius: BorderRadius.circular(18 * s),
                                    child: Container(
                                      constraints: BoxConstraints(
                                        minWidth: _skillWidth(skill) * s,
                                        minHeight: 36 * s,
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16 * s,
                                        vertical: 9 * s,
                                      ),
                                      child: Text(
                                        skill,
                                        style: _text(
                                          12,
                                          18,
                                          s,
                                          color:
                                              _memberSkills[_selectedMember]
                                                  .contains(skill)
                                              ? homeRed
                                              : homeMuted,
                                          weight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),

                        SizedBox(height: 24 * s),
                        Container(
                          padding: EdgeInsets.all(12 * s),
                          decoration: BoxDecoration(
                            color: homeSurface,
                            borderRadius: BorderRadius.circular(20 * s),
                          ),
                          child: Row(
                            children: [
                              Image.asset(
                                'assets/temutim/robot.png',
                                width: 72 * s,
                                height: 72 * s,
                                excludeFromSemantics: true,
                              ),
                              SizedBox(width: 10 * s),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Kamu yang memilih anggota',
                                      style: _text(
                                        12,
                                        18,
                                        s,
                                        weight: FontWeight.w500,
                                      ),
                                    ),
                                    SizedBox(height: 4 * s),
                                    Text(
                                      'Pilih skill yang melengkapi tim. Undangan tetap keputusanmu.',
                                      style: _text(12, 18, s, color: homeMuted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 16 * s),
                        Text(
                          'Lomba memakai data contoh. Kebutuhan tim disimpan ke akunmu.',
                          style: _text(12, 18, s, color: homeMuted),
                        ),
                        if (_loading)
                          Padding(
                            padding: EdgeInsets.only(top: 12 * s),
                            child: Text(
                              'Memuat kebutuhan tim…',
                              style: _text(12, 18, s, color: homeMuted),
                            ),
                          ),
                        if (_error != null) ...[
                          SizedBox(height: 12 * s),
                          Text(
                            _error!,
                            style: _text(12, 18, s, color: homeRed),
                          ),
                          if (!_saving)
                            TextButton(
                              onPressed: () {
                                _edited.clear();
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (mounted) _restore(force: true);
                                });
                              },
                              child: const Text('Muat ulang kebutuhan'),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: homeBorder)),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 24 * s,
                    vertical: 13 * s,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const ValueKey('team-save'),
                      onPressed: valid ? _save : null,
                      style: FilledButton.styleFrom(
                        minimumSize: Size.fromHeight(50 * s),
                        padding: EdgeInsets.symmetric(vertical: 13 * s),
                        backgroundColor: homeRed,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: _saving
                            ? homeRed
                            : homeSurface,
                        disabledForegroundColor: homeMuted,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25 * s),
                        ),
                      ),
                      child: Text(
                        _saving ? 'Menyimpan…' : 'Simpan kebutuhan',
                        style: _text(
                          16,
                          24,
                          s,
                          color: valid || _saving ? Colors.white : homeMuted,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: bottom),
              ],
            );
          },
        ),
      ),
    ),
  );
}
