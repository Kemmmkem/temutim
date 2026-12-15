import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/competition.dart';
import '../services/account_service.dart';
import '../services/competition_repository.dart';
import 'admin_ui.dart';
import '../widgets/competition_poster_image.dart';

class CompetitionEditorPage extends StatefulWidget {
  const CompetitionEditorPage({
    super.key,
    required this.repository,
    required this.user,
    this.initial,
  });
  final CompetitionRepository repository;
  final AccountUser user;
  final Competition? initial;

  @override
  State<CompetitionEditorPage> createState() => _CompetitionEditorPageState();
}

class _CompetitionEditorPageState extends State<CompetitionEditorPage> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title ?? '');
  late final _organizer = TextEditingController(
    text: widget.initial?.organizer ?? '',
  );
  late final _description = TextEditingController(
    text: widget.initial?.description ?? '',
  );
  late final _url = TextEditingController(
    text: widget.initial?.registrationUrl ?? '',
  );
  late String _category = widget.initial?.category ?? 'Business case';
  late String _level = widget.initial?.level ?? 'Nasional';
  late DateTime _deadline =
      widget.initial?.registrationDeadline ??
      DateTime.now().add(const Duration(days: 30));
  late DateTime? _publicationAt = widget.initial?.publicationAt;
  Competition? _saved;
  bool _busy = false;
  String? _error;
  Uint8List? _posterBytes;
  String? _posterFileName;
  bool _clearPoster = false, _pickingPoster = false;

  Competition get _base =>
      _saved ??
      widget.initial ??
      Competition(
        id: widget.repository.newId(),
        title: '',
        organizer: '',
        category: _category,
        level: _level,
        description: '',
        registrationUrl: '',
        registrationDeadline: _deadline,
        status: CompetitionStatus.draft,
        creatorUid: widget.user.uid,
        lastEditorUid: widget.user.uid,
        revision: 0,
      );

  @override
  void dispose() {
    _title.dispose();
    _organizer.dispose();
    _description.dispose();
    _url.dispose();
    super.dispose();
  }

  Competition _value(CompetitionStatus status) => _base.copyWith(
    title: _title.text,
    organizer: _organizer.text,
    category: _category,
    level: _level,
    description: _description.text,
    registrationUrl: _url.text,
    clearPoster: _clearPoster,
    posterUrl: _base.posterUrl,
    registrationDeadline: _deadline,
    status: status,
    publicationAt: status == CompetitionStatus.scheduled
        ? _publicationAt
        : null,
    clearPublicationAt: status != CompetitionStatus.scheduled,
    lastEditorUid: widget.user.uid,
  );

  Future<void> _save(CompetitionStatus status) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    var value = _value(status);
    if (!competitionTransitionAllowed(_base.status, status)) {
      setState(
        () => _error =
            'Status ${_base.status.label} tidak bisa diubah ke '
            '${status.label}. Muat ulang detail lomba.',
      );
      return;
    }
    if (status != CompetitionStatus.draft) {
      final errors = value.publicationErrors(DateTime.now());
      if (errors.isNotEmpty) {
        setState(() => _error = errors.join('\n'));
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final oldPoster = _base.posterUrl;
    String? uploadedPath;
    try {
      if (_posterBytes != null && _posterFileName != null) {
        uploadedPath = await widget.repository.uploadPoster(
          competitionId: value.id,
          fileName: _posterFileName!,
          bytes: _posterBytes!,
        );
        value = value.copyWith(posterUrl: uploadedPath, clearPoster: false);
      }
      final saved = await widget.repository.save(
        value,
        expectedRevision: _base.revision,
      );
      if (!mounted) return;
      setState(() => _saved = saved);
      if (oldPoster != null && oldPoster != saved.posterUrl) {
        await widget.repository.deletePoster(oldPoster);
      }
      if (!mounted) return;
      setState(() {
        _posterBytes = null;
        _posterFileName = null;
        _clearPoster = false;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_success(status))));
    } catch (error) {
      if (uploadedPath != null) {
        await widget.repository.deletePoster(uploadedPath);
      }
      if (mounted) {
        setState(() {
          _error = error is CompetitionProblem
              ? error.message
              : 'Perubahan belum dapat disimpan. Coba lagi.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickPoster() async {
    if (_busy || _pickingPoster) return;
    setState(() => _pickingPoster = true);
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (picked == null) return;
      final bytes = BytesBuilder(copy: false);
      var count = 0;
      await for (final chunk in picked.readAsByteStream()) {
        count += chunk.length;
        if (count > 10 * 1024 * 1024) {
          throw const CompetitionProblem(
            'Poster harus berukuran maksimal 10 MB.',
          );
        }
        bytes.add(chunk);
      }
      if (count == 0) throw const CompetitionProblem('File poster kosong.');
      if (mounted) {
        setState(() {
          _posterBytes = bytes.takeBytes();
          _posterFileName = picked.name;
          _clearPoster = false;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is CompetitionProblem
              ? error.message
              : 'Poster belum dapat dibuka. Coba pilih file lain.',
        );
      }
    } finally {
      if (mounted) setState(() => _pickingPoster = false);
    }
  }

  Future<void> _confirm(CompetitionStatus status) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          status == CompetitionStatus.published &&
                  _base.status == CompetitionStatus.archived
              ? 'Pulihkan dan terbitkan lomba?'
              : _confirmationTitle(status),
        ),
        content: Text(
          status == CompetitionStatus.published &&
                  _base.status == CompetitionStatus.archived
              ? 'Lomba arsip akan dipulihkan dan langsung ditampilkan kepada mahasiswa.'
              : _confirmationText(status),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (approved == true) await _save(status);
  }

  Future<void> _pickDeadline() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      helpText: 'Pilih tenggat pendaftaran',
    );
    if (value != null) setState(() => _deadline = value);
  }

  Future<void> _pickPublication() async {
    final initial =
        _publicationAt ?? DateTime.now().add(const Duration(days: 1));
    final value = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now(),
      lastDate: _deadline,
      helpText: 'Pilih jadwal publikasi',
    );
    if (value != null) {
      setState(
        () => _publicationAt = DateTime(value.year, value.month, value.day, 8),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _saved ?? widget.initial;
    return Scaffold(
      backgroundColor: adminSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: adminInk,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: Text(
          current == null ? 'Tambah lomba' : 'Detail lomba',
          style: adminText(
            18,
            24,
            weight: FontWeight.w700,
          ).copyWith(fontFamily: 'Inter'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            if (current != null) ...[
              Row(
                children: [
                  _status(current.status),
                  const Spacer(),
                  Text(
                    'Revisi ${current.revision}',
                    style: adminText(11, 16, color: adminMuted),
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],
            _posterField(),
            const SizedBox(height: 18),
            _field(_title, 'Nama lomba', 'Contoh: Business Case Challenge'),
            _field(_organizer, 'Penyelenggara', 'Nama lembaga penyelenggara'),
            DropdownButtonFormField<String>(
              initialValue: _category,
              style: adminText(14, 20),
              decoration: _inputDecoration('Kategori'),
              items:
                  const [
                        'Business case',
                        'Karya ilmiah',
                        'Hackathon',
                        'Desain UI/UX',
                        'PKM',
                        'Data science',
                        'Esai',
                        'Debat',
                        'Inovasi teknologi',
                      ]
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _category = value!),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _level,
              style: adminText(14, 20),
              decoration: _inputDecoration('Tingkat lomba'),
              items: const ['Kampus', 'Regional', 'Nasional', 'Internasional']
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  )
                  .toList(),
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _level = value!),
            ),
            const SizedBox(height: 16),
            _field(
              _description,
              'Deskripsi',
              'Tujuan, ketentuan utama, dan informasi penting.',
              lines: 5,
            ),
            _field(
              _url,
              'Tautan resmi',
              'https://...',
              keyboard: TextInputType.url,
            ),
            _dateField('Tenggat pendaftaran', _deadline, _pickDeadline),
            const SizedBox(height: 12),
            _dateField(
              'Jadwal publikasi',
              _publicationAt,
              _pickPublication,
              optional: true,
            ),
            const SizedBox(height: 8),
            Text(
              _publicationAt == null
                  ? 'Poster opsional. Biarkan jadwal kosong untuk menerbitkan '
                        'lomba sekarang.'
                  : 'Poster opsional. Pilih “Terbitkan sekarang” untuk langsung '
                        'menampilkan lomba.',
              style: adminText(11, 17, color: adminMuted),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: adminPink,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _error!,
                    style: adminText(12, 18, color: adminRed),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            _publishNowButton(),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _busy ? null : () => _save(CompetitionStatus.draft),
              style: OutlinedButton.styleFrom(
                foregroundColor: adminInk,
                side: const BorderSide(color: adminBorder),
                minimumSize: const Size.fromHeight(48),
                shape: const StadiumBorder(),
                textStyle: adminText(14, 20, weight: FontWeight.w600),
              ),
              child: Text(_busy ? 'Menyimpan…' : 'Simpan draft'),
            ),
            if (_publicationAt != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _confirm(CompetitionStatus.scheduled),
                style: OutlinedButton.styleFrom(
                  foregroundColor: adminRed,
                  side: BorderSide(color: adminRed.withValues(alpha: 0.35)),
                  minimumSize: const Size.fromHeight(48),
                  shape: const StadiumBorder(),
                  textStyle: adminText(14, 20, weight: FontWeight.w600),
                ),
                icon: const Icon(Icons.calendar_month_outlined, size: 18),
                label: const Text('Jadwalkan publikasi'),
              ),
            ],
            if (current?.status == CompetitionStatus.published) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _confirm(CompetitionStatus.draft),
                child: const Text('Tarik publikasi'),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _confirm(CompetitionStatus.ended),
                child: const Text('Tandai berakhir'),
              ),
            ],
            if (current != null &&
                current.status != CompetitionStatus.archived) ...[
              const SizedBox(height: 4),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _confirm(CompetitionStatus.archived),
                child: const Text('Arsipkan lomba'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _posterField() {
    final currentPoster = _clearPoster ? null : _base.posterUrl;
    final hasPoster = _posterBytes != null || currentPoster != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Poster lomba · opsional',
          style: adminText(13, 20, weight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        if (hasPoster)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: _posterBytes != null
                ? Image.memory(_posterBytes!, height: 180, fit: BoxFit.cover)
                : CompetitionPosterImage(path: currentPoster, height: 180),
          )
        else
          Container(
            height: 116,
            decoration: BoxDecoration(
              color: adminSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: adminBorder),
            ),
            child: const Icon(
              Icons.image_outlined,
              color: adminMuted,
              size: 32,
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy || _pickingPoster ? null : _pickPoster,
                icon: Icon(
                  _pickingPoster ? Icons.hourglass_top : Icons.upload_outlined,
                ),
                label: Text(
                  _pickingPoster
                      ? 'Memilih…'
                      : hasPoster
                      ? 'Ganti poster'
                      : 'Pilih poster',
                ),
              ),
            ),
            if (hasPoster) ...[
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Hapus poster',
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _posterBytes = null;
                        _posterFileName = null;
                        _clearPoster = true;
                      }),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ],
        ),
        Text(
          'JPG, PNG, atau WebP · maksimal 10 MB',
          style: adminText(11, 16, color: adminMuted),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String hint, {
    int lines = 1,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      enabled: !_busy,
      maxLines: lines,
      keyboardType: keyboard,
      style: adminText(14, 21),
      decoration: _inputDecoration(label, hint: hint),
    ),
  );

  InputDecoration _inputDecoration(
    String label, {
    String? hint,
    Widget? suffixIcon,
  }) => InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    labelStyle: adminText(12, 18, color: adminMuted),
    floatingLabelStyle: adminText(
      12,
      18,
      color: adminRed,
      weight: FontWeight.w600,
    ),
    hintStyle: adminText(13, 19, color: adminMuted),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: adminBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: adminBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: adminRed, width: 1.4),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: adminRed),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: const BorderSide(color: adminRed, width: 1.4),
    ),
    suffixIcon: suffixIcon,
  );

  Widget _publishNowButton() => Material(
    color: Colors.transparent,
    child: Ink(
      decoration: BoxDecoration(
        gradient: adminRedGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: adminRed.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        onTap: _busy ? null : () => _confirm(CompetitionStatus.published),
        borderRadius: BorderRadius.circular(26),
        child: SizedBox(
          height: 52,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.publish_rounded,
                  color: Colors.white,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Text(
                  _busy
                      ? 'Menerbitkan…'
                      : _base.status == CompetitionStatus.archived
                      ? 'Pulihkan & terbitkan'
                      : 'Terbitkan sekarang',
                  style: adminText(
                    14,
                    20,
                    color: Colors.white,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _dateField(
    String label,
    DateTime? value,
    VoidCallback onTap, {
    bool optional = false,
  }) => Semantics(
    button: true,
    label: label,
    child: InkWell(
      onTap: _busy ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: _inputDecoration(
          optional ? '$label · opsional' : label,
          suffixIcon: const Icon(Icons.calendar_month_outlined),
        ),
        child: Text(
          value == null ? 'Belum dipilih' : _date(value),
          style: adminText(
            14,
            21,
            color: value == null ? adminMuted : adminInk,
          ),
        ),
      ),
    ),
  );

  Widget _status(CompetitionStatus value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: adminPink,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      value.label,
      style: adminText(11, 16, color: adminRed, weight: FontWeight.w600),
    ),
  );
}

String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

String _success(CompetitionStatus status) => switch (status) {
  CompetitionStatus.draft => 'Draft lomba tersimpan.',
  CompetitionStatus.scheduled => 'Publikasi lomba telah dijadwalkan.',
  CompetitionStatus.published => 'Lomba sudah diterbitkan.',
  CompetitionStatus.ended => 'Lomba ditandai telah berakhir.',
  CompetitionStatus.archived => 'Lomba sudah diarsipkan.',
};

String _confirmationTitle(CompetitionStatus status) => switch (status) {
  CompetitionStatus.published => 'Terbitkan lomba?',
  CompetitionStatus.scheduled => 'Jadwalkan publikasi?',
  CompetitionStatus.draft => 'Tarik publikasi?',
  CompetitionStatus.ended => 'Tandai lomba berakhir?',
  CompetitionStatus.archived => 'Arsipkan lomba?',
};

String _confirmationText(CompetitionStatus status) => switch (status) {
  CompetitionStatus.published =>
    'Informasi ini akan langsung terlihat oleh mahasiswa.',
  CompetitionStatus.scheduled =>
    'Informasi akan menunggu proses publikasi terjadwal pada backend.',
  CompetitionStatus.draft =>
    'Informasi tidak lagi muncul pada halaman mahasiswa.',
  CompetitionStatus.ended =>
    'Informasi tidak lagi ditawarkan sebagai lomba aktif.',
  CompetitionStatus.archived => 'Lomba tidak tampil kepada mahasiswa, tetapi dapat dipulihkan dan diterbitkan kembali nanti.',
};
