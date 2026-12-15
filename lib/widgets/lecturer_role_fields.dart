import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/lecturer_activity.dart';
import '../models/lecturer_role_catalog.dart';
import 'lecturer_ui.dart';
import 'student_navigation.dart';

InputDecoration roleInput(String hint, double s, {String? suffix}) =>
    InputDecoration(
      hintText: hint,
      hintStyle: lecturerText(14 * s, 22 * s, color: homeMuted),
      filled: true,
      fillColor: homeSurface,
      isDense: true,
      suffixIcon: suffix == null
          ? null
          : Padding(
              padding: EdgeInsets.only(right: 16 * s),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  suffix,
                  style: lecturerText(12 * s, 18 * s, color: homeMuted),
                ),
              ),
            ),
      suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16 * s,
        vertical: 11 * s,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28 * s),
        borderSide: const BorderSide(color: homeBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28 * s),
        borderSide: const BorderSide(color: homeBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28 * s),
        borderSide: const BorderSide(color: homeRed),
      ),
    );

class LecturerRoleFields extends StatefulWidget {
  const LecturerRoleFields({
    super.key,
    required this.countController,
    required this.kind,
    required this.roles,
    required this.onCountChanged,
    required this.onRolesChanged,
    required this.showError,
  });
  final TextEditingController countController;
  final ActivityKind kind;
  final List<ActivityRole> roles;
  final ValueChanged<String> onCountChanged;
  final ValueChanged<List<ActivityRole>> onRolesChanged;
  final bool showError;
  @override
  State<LecturerRoleFields> createState() => _LecturerRoleFieldsState();
}

class _LecturerRoleFieldsState extends State<LecturerRoleFields> {
  bool _editing = false;
  int _next = 0;
  int get _total => int.tryParse(widget.countController.text) ?? 0;
  int get _allocated => widget.roles.fold(0, (n, r) => n + r.quantity);
  Future<void> _edit([ActivityRole? previous]) async {
    if (_editing) return;
    _editing = true;
    final others = _allocated - (previous?.quantity ?? 0);
    final id =
        previous?.id ??
        'draft-${DateTime.now().microsecondsSinceEpoch}-${++_next}';
    try {
      final result = await showModalBottomSheet<ActivityRole>(
        context: context,
        isScrollControlled: true,
        enableDrag: false,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (_) => LecturerRoleEditor(
          kind: widget.kind,
          id: id,
          initial: previous,
          available: math.max(0, _total - others),
        ),
      );
      if (result != null && mounted) {
        widget.onRolesChanged(
          previous == null
              ? [...widget.roles, result]
              : [
                  for (final r in widget.roles)
                    if (r.id == previous.id) result else r,
                ],
        );
      }
    } finally {
      _editing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = math.min(MediaQuery.sizeOf(context).width / 390, 1.2),
        validTotal = _total >= 1 && _total <= 100;
    Widget gap(double h) => SizedBox(height: h * s);
    Widget text(
      String v,
      double size,
      double line, {
      bool bold = false,
      Color color = homeInk,
    }) => Text(
      v,
      style: lecturerText(
        size * s,
        line * s,
        color: color,
        weight: bold ? FontWeight.w600 : FontWeight.w400,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        text('Siapa yang dibutuhkan?', 18, 24, bold: true),
        gap(8),
        text(
          'Tentukan jumlah mahasiswa dan\nkomposisi peran untuk kegiatanmu.',
          14,
          22,
          color: homeMuted,
        ),
        gap(20),
        text('Jumlah mahasiswa', 13, 20, bold: true),
        gap(8),
        TextField(
          key: const ValueKey('need-count'),
          controller: widget.countController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          onChanged: widget.onCountChanged,
          style: lecturerText(14 * s, 22 * s),
          decoration: roleInput('Masukkan jumlah', s, suffix: 'mahasiswa'),
        ),
        gap(12),
        text(
          widget.showError && !validTotal
              ? 'Isi jumlah mahasiswa antara 1 dan 100.'
              : 'Setiap mahasiswa memiliki peran dalam kegiatan.',
          12,
          18,
          color: widget.showError && !validTotal ? homeRed : homeMuted,
        ),
        gap(20),
        text('Peran dan skill', 18, 24, bold: true),
        gap(12),
        if (!validTotal)
          Container(
            padding: EdgeInsets.all(16 * s),
            decoration: BoxDecoration(
              color: homeSurface,
              borderRadius: BorderRadius.circular(20 * s),
            ),
            child: text(
              'Isi jumlah mahasiswa untuk melihat\nkomposisi peran yang dibutuhkan.',
              14,
              22,
              color: homeMuted,
            ),
          )
        else ...[
          if (widget.roles.isEmpty)
            Container(
              padding: EdgeInsets.all(16 * s),
              decoration: BoxDecoration(
                color: homeSurface,
                borderRadius: BorderRadius.circular(20 * s),
              ),
              child: text(
                'Tambahkan peran dan skill yang dibutuhkan. Satu peran bisa diisi beberapa mahasiswa.',
                14,
                22,
                color: homeMuted,
              ),
            ),
          for (final r in widget.roles) ...[
            Container(
              key: ValueKey('need-role-${r.id}'),
              padding: EdgeInsets.all(16 * s),
              decoration: BoxDecoration(
                color: homeSurface,
                borderRadius: BorderRadius.circular(20 * s),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: text(r.title, 16, 24, bold: true)),
                      IconButton(
                        key: ValueKey('role-edit-${r.id}'),
                        tooltip: 'Ubah peran ${r.title}',
                        onPressed: () => _edit(r),
                        icon: Image.asset(
                          'assets/temutim/team-pencil.png',
                          width: 20 * s,
                          height: 20 * s,
                          color: homeMuted,
                          excludeFromSemantics: true,
                        ),
                      ),
                      IconButton(
                        key: ValueKey('role-delete-${r.id}'),
                        tooltip: 'Hapus peran ${r.title}',
                        onPressed: () => widget.onRolesChanged(
                          widget.roles.where((x) => x.id != r.id).toList(),
                        ),
                        icon: lecturerIcon('x', 20 * s, color: homeRed),
                      ),
                    ],
                  ),
                  text(
                    '${r.quantity} mahasiswa',
                    13,
                    20,
                    bold: true,
                    color: homeRed,
                  ),
                  gap(8),
                  Wrap(
                    spacing: 6 * s,
                    runSpacing: 6 * s,
                    children: [
                      for (final id in r.skillIds)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10 * s,
                            vertical: 6 * s,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16 * s),
                          ),
                          child: text(
                            lecturerSkills[id]!,
                            12,
                            18,
                            color: homeMuted,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            gap(12),
          ],
          Semantics(
            liveRegion: true,
            child: text(
              '$_allocated dari $_total mahasiswa sudah ditentukan',
              13,
              20,
              bold: true,
              color: _allocated > _total ? homeRed : homeInk,
            ),
          ),
          gap(4),
          if (_allocated < _total)
            text(
              'Masih ada ${_total - _allocated} mahasiswa yang perlu ditentukan perannya.',
              12,
              18,
              color: homeMuted,
            ),
          if (_allocated > _total)
            text(
              'Pembagian peran melebihi jumlah mahasiswa. Sesuaikan jumlah pada kartu peran.',
              12,
              18,
              color: homeRed,
            ),
          if (widget.showError && _allocated != _total) ...[
            gap(8),
            text(
              'Tentukan peran dan skill untuk seluruh mahasiswa sebelum melanjutkan.',
              12,
              18,
              color: homeRed,
            ),
          ],
          gap(12),
          if (widget.roles.length < 5)
            OutlinedButton.icon(
              key: const ValueKey('need-add-role'),
              onPressed: _allocated < _total ? () => _edit() : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: homeRed,
                side: const BorderSide(color: homeBorder),
                minimumSize: Size(0, 44 * s),
                shape: const StadiumBorder(),
                padding: EdgeInsets.all(10 * s),
              ),
              icon: Text(
                '+',
                style: lecturerText(20 * s, 20 * s, color: homeRed),
              ),
              label: const Text('Tambah peran'),
            )
          else
            text('Maksimal 5 kelompok peran.', 12, 18, color: homeMuted),
        ],
        gap(16),
        text(
          'Prioritaskan mahasiswa yang tersedia\ndan bersedia mengikuti kegiatanmu.',
          14,
          22,
          color: homeMuted,
        ),
      ],
    );
  }
}

class LecturerRoleEditor extends StatefulWidget {
  const LecturerRoleEditor({
    super.key,
    required this.kind,
    required this.id,
    required this.available,
    this.initial,
  });
  final ActivityKind kind;
  final String id;
  final int available;
  final ActivityRole? initial;
  @override
  State<LecturerRoleEditor> createState() => _LecturerRoleEditorState();
}

class _LecturerRoleEditorState extends State<LecturerRoleEditor> {
  late final _name = TextEditingController(text: widget.initial?.title ?? '');
  late final _quantity = TextEditingController(
    text: widget.initial?.quantity.toString() ?? '',
  );
  late List<String> _skills = List.of(widget.initial?.skillIds ?? []);
  final _form = GlobalKey<FormState>();
  bool _closing = false, _picking = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    super.dispose();
  }

  void _close() {
    if (_closing || !ModalRoute.of(context)!.isCurrent) return;
    _closing = true;
    Navigator.pop(context);
  }

  void _done() {
    if (_closing ||
        !ModalRoute.of(context)!.isCurrent ||
        !_form.currentState!.validate()) {
      return;
    }
    if (_skills.isEmpty) {
      setState(() => _error = 'Pilih minimal satu skill utama.');
      return;
    }
    _closing = true;
    Navigator.pop(
      context,
      ActivityRole.custom(
        id: widget.id,
        title: _name.text.trim(),
        quantity: int.parse(_quantity.text),
        skillIds: List.unmodifiable(_skills),
      ),
    );
  }

  Future<void> _pick() async {
    if (_picking || _closing) return;
    _picking = true;
    FocusScope.of(context).unfocus();
    try {
      final ids = await showModalBottomSheet<List<String>>(
        context: context,
        isScrollControlled: true,
        enableDrag: false,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (_) => LecturerSkillPicker(
          selected: _skills,
          suggested:
              (widget.kind == ActivityKind.scientific
                      ? scientificRoleSuggestions
                      : communityRoleSuggestions)
                  .where((r) => r.name == _name.text)
                  .expand((r) => r.skills)
                  .toList(),
        ),
      );
      if (ids != null && mounted) {
        setState(() {
          _skills = ids;
          _error = null;
        });
      }
    } finally {
      _picking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = math.min(MediaQuery.sizeOf(context).width / 390, 1.2),
        inset = MediaQuery.viewInsetsOf(context).bottom;
    Widget gap(double h) => SizedBox(height: h * s);
    Widget label(String v) =>
        Text(v, style: lecturerText(13 * s, 20 * s, weight: FontWeight.w600));
    final suggestions = widget.kind == ActivityKind.scientific
        ? scientificRoleSuggestions
        : communityRoleSuggestions;
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) _closing = true;
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .94 - inset,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24 * s,
              14 * s,
              24 * s,
              math.max(34 * s, MediaQuery.paddingOf(context).bottom),
            ),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.initial == null
                              ? 'Tambah peran'
                              : 'Ubah peran',
                          style: lecturerText(
                            18 * s,
                            24 * s,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup peran',
                        onPressed: _close,
                        icon: lecturerIcon('x', 20 * s),
                      ),
                    ],
                  ),
                  gap(12),
                  label('Nama peran'),
                  gap(8),
                  TextFormField(
                    key: const ValueKey('role-name'),
                    controller: _name,
                    style: lecturerText(14 * s, 22 * s),
                    decoration: roleInput('Tulis atau pilih peran', s),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Isi nama peran.'
                        : v.trim().length > 80
                        ? 'Maksimal 80 karakter.'
                        : null,
                  ),
                  gap(8),
                  Text(
                    'Saran untuk ${widget.kind.label.toLowerCase()}',
                    style: lecturerText(12 * s, 18 * s, color: homeMuted),
                  ),
                  gap(8),
                  Wrap(
                    spacing: 6 * s,
                    runSpacing: 6 * s,
                    children: [
                      for (var i = 0; i < suggestions.length; i++)
                        ActionChip(
                          key: ValueKey('role-suggestion-$i'),
                          label: Text(
                            suggestions[i].name,
                            style: lecturerText(
                              12 * s,
                              18 * s,
                              color: homeMuted,
                            ),
                          ),
                          backgroundColor: homeSurface,
                          side: const BorderSide(color: homeBorder),
                          onPressed: () => setState(() {
                            _name.text = suggestions[i].name;
                            if (_skills.isEmpty) {
                              _skills = List.of(suggestions[i].skills);
                            }
                          }),
                        ),
                    ],
                  ),
                  gap(20),
                  label('Jumlah mahasiswa untuk peran ini'),
                  gap(8),
                  TextFormField(
                    key: const ValueKey('role-quantity'),
                    controller: _quantity,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    style: lecturerText(14 * s, 22 * s),
                    decoration: roleInput(
                      'Masukkan jumlah',
                      s,
                      suffix: 'mahasiswa',
                    ),
                    validator: (v) {
                      final n = int.tryParse(v ?? '') ?? 0;
                      return n < 1
                          ? 'Isi minimal 1 mahasiswa.'
                          : n >
                                math.max(
                                  widget.available,
                                  widget.initial?.quantity ?? 0,
                                )
                          ? 'Maksimal ${math.max(widget.available, widget.initial?.quantity ?? 0)} mahasiswa tersedia untuk peran ini.'
                          : null;
                    },
                  ),
                  gap(8),
                  Text(
                    widget.initial != null &&
                            widget.available < widget.initial!.quantity
                        ? 'Kurangi jumlah pada peran ini agar pembagian sesuai dengan total mahasiswa.'
                        : '${widget.available} mahasiswa tersedia untuk peran ini.',
                    style: lecturerText(12 * s, 18 * s, color: homeMuted),
                  ),
                  gap(20),
                  label('Skill utama'),
                  gap(8),
                  Text(
                    'Pilih 2–3 skill utama agar kebutuhanmu jelas. Maksimal 6 skill.',
                    style: lecturerText(12 * s, 18 * s, color: homeMuted),
                  ),
                  gap(8),
                  Wrap(
                    spacing: 6 * s,
                    runSpacing: 6 * s,
                    children: [
                      for (final id in _skills)
                        InputChip(
                          label: Text(
                            lecturerSkills[id]!,
                            style: lecturerText(12 * s, 18 * s, color: homeRed),
                          ),
                          backgroundColor: homePink,
                          deleteIcon: lecturerIcon('x', 14 * s, color: homeRed),
                          onDeleted: () => setState(() => _skills.remove(id)),
                        ),
                    ],
                  ),
                  gap(8),
                  OutlinedButton(
                    key: const ValueKey('role-pick-skills'),
                    onPressed: _pick,
                    style: OutlinedButton.styleFrom(foregroundColor: homeRed),
                    child: const Text('Pilih skill'),
                  ),
                  if (_error != null) ...[
                    gap(8),
                    Text(
                      _error!,
                      style: lecturerText(12 * s, 18 * s, color: homeRed),
                    ),
                  ],
                  gap(20),
                  lecturerButton(
                    'Simpan peran',
                    _done,
                    s,
                    key: const ValueKey('role-done'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LecturerSkillPicker extends StatefulWidget {
  const LecturerSkillPicker({
    super.key,
    required this.selected,
    required this.suggested,
  });
  final List<String> selected, suggested;
  @override
  State<LecturerSkillPicker> createState() => _LecturerSkillPickerState();
}

class _LecturerSkillPickerState extends State<LecturerSkillPicker> {
  late final _selected = Set<String>.of(widget.selected);
  String _query = '';
  bool _closing = false;
  void _close([bool save = false]) {
    if (_closing || !ModalRoute.of(context)!.isCurrent) return;
    _closing = true;
    Navigator.pop(context, save ? _selected.toList() : null);
  }

  @override
  Widget build(BuildContext context) {
    final s = math.min(MediaQuery.sizeOf(context).width / 390, 1.2),
        inset = MediaQuery.viewInsetsOf(context).bottom;
    final ids =
        [
              ...widget.suggested,
              ...lecturerSkills.keys.where(
                (id) => !widget.suggested.contains(id),
              ),
            ]
            .where(
              (id) => lecturerSkills[id]!.toLowerCase().contains(
                _query.trim().toLowerCase(),
              ),
            )
            .toList();
    return PopScope(
      onPopInvokedWithResult: (p, result) {
        if (p) _closing = true;
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .9 - inset,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24 * s,
              12 * s,
              24 * s,
              math.max(16 * s, MediaQuery.paddingOf(context).bottom),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pilih skill (${_selected.length}/6)',
                        style: lecturerText(
                          18 * s,
                          24 * s,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup pilihan skill',
                      onPressed: () => _close(),
                      icon: lecturerIcon('x', 20 * s),
                    ),
                  ],
                ),
                TextField(
                  key: const ValueKey('role-skill-search'),
                  onChanged: (v) => setState(() => _query = v),
                  style: lecturerText(14 * s, 22 * s),
                  decoration: roleInput('Cari skill', s),
                ),
                SizedBox(height: 8 * s),
                Expanded(
                  child: ids.isEmpty
                      ? const Center(
                          child: Text('Skill tidak ditemukan. Coba kata lain.'),
                        )
                      : ListView(
                          children: [
                            for (final id in ids)
                              CheckboxListTile(
                                key: ValueKey('role-skill-$id'),
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  lecturerSkills[id]!,
                                  style: lecturerText(14 * s, 22 * s),
                                ),
                                value: _selected.contains(id),
                                activeColor: homeRed,
                                subtitle: widget.suggested.contains(id)
                                    ? Text(
                                        'Disarankan untuk peran ini',
                                        style: lecturerText(
                                          11 * s,
                                          16 * s,
                                          color: homeMuted,
                                        ),
                                      )
                                    : null,
                                onChanged:
                                    !_selected.contains(id) &&
                                        _selected.length >= 6
                                    ? null
                                    : (v) => setState(() {
                                        if (v == true) {
                                          _selected.add(id);
                                        } else {
                                          _selected.remove(id);
                                        }
                                      }),
                              ),
                          ],
                        ),
                ),
                SizedBox(height: 8 * s),
                SizedBox(
                  width: double.infinity,
                  child: lecturerButton(
                    'Gunakan skill',
                    () => _close(true),
                    s,
                    key: const ValueKey('role-skills-done'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
