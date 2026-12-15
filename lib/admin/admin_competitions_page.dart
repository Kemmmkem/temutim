import 'package:flutter/material.dart';

import '../models/competition.dart';
import '../services/account_service.dart';
import '../services/competition_repository.dart';
import 'competition_editor_page.dart';
import 'admin_ui.dart';

class AdminCompetitionsPage extends StatefulWidget {
  const AdminCompetitionsPage({
    super.key,
    required this.repository,
    required this.user,
    this.createOnOpen = false,
  });
  final CompetitionRepository repository;
  final AccountUser user;
  final bool createOnOpen;

  @override
  State<AdminCompetitionsPage> createState() => _AdminCompetitionsPageState();
}

class _AdminCompetitionsPageState extends State<AdminCompetitionsPage> {
  final _search = TextEditingController();
  CompetitionStatus? _status;
  bool _openedInitialEditor = false;

  @override
  void initState() {
    super.initState();
    if (widget.createOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _create());
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_openedInitialEditor && widget.createOnOpen) return;
    _openedInitialEditor = true;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CompetitionEditorPage(
          repository: widget.repository,
          user: widget.user,
        ),
      ),
    );
  }

  Future<void> _edit(Competition item) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CompetitionEditorPage(
        repository: widget.repository,
        user: widget.user,
        initial: item,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      backgroundColor: Colors.white,
      foregroundColor: adminInk,
      elevation: 0,
      title: Text(
        'Informasi lomba',
        style: adminText(18, 24, weight: FontWeight.w600),
      ),
      actions: [
        IconButton(
          tooltip: 'Tambah lomba',
          onPressed: _create,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            children: [
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Cari nama, penyelenggara, atau kategori',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () => setState(_search.clear),
                          icon: const Icon(Icons.close_rounded),
                        ),
                  filled: true,
                  fillColor: adminSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<CompetitionStatus?>(
                initialValue: _status,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Semua status'),
                  ),
                  for (final status in CompetitionStatus.values)
                    DropdownMenuItem(value: status, child: Text(status.label)),
                ],
                onChanged: (value) => setState(() => _status = value),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Competition>>(
            stream: widget.repository.watchForAdmin(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return AdminAsyncMessage(
                  title: 'Daftar lomba belum dapat dimuat',
                  description: _problem(snapshot.error),
                  icon: Icons.cloud_off_outlined,
                );
              }
              final rows = (snapshot.data ?? const <Competition>[])
                  .where(
                    (item) => item.matches(_search.text, statusFilter: _status),
                  )
                  .toList();
              if (rows.isEmpty) {
                return AdminAsyncMessage(
                  title: _search.text.isEmpty && _status == null
                      ? 'Belum ada informasi lomba'
                      : 'Lomba tidak ditemukan',
                  description: _search.text.isEmpty && _status == null
                      ? 'Buat draft pertama lalu tinjau sebelum diterbitkan.'
                      : 'Ubah kata kunci atau filter status.',
                  icon: Icons.emoji_events_outlined,
                  actionLabel: _search.text.isEmpty && _status == null
                      ? 'Tambah lomba'
                      : null,
                  onAction: _search.text.isEmpty && _status == null
                      ? _create
                      : null,
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                itemCount: rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _row(rows[index]),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _row(Competition item) => Material(
    color: Colors.white,
    elevation: 1,
    shadowColor: adminCardShadowColor,
    shape: adminCardShape(),
    child: InkWell(
      onTap: () => _edit(item),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.status.label.toUpperCase(),
                    style: adminText(
                      9,
                      14,
                      color: adminRed,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.title.isEmpty ? 'Draft tanpa judul' : item.title,
                    style: adminText(14, 20, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.organizer.isEmpty
                        ? 'Penyelenggara belum diisi'
                        : item.organizer,
                    style: adminText(11, 17, color: adminMuted),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Tenggat ${_date(item.registrationDeadline)} · Revisi ${item.revision}',
                    style: adminText(10, 16, color: adminMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: adminRed),
          ],
        ),
      ),
    ),
  );
}

String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

String _problem(Object? error) => error is CompetitionProblem
    ? error.message
    : 'Periksa koneksi dan izin akun, lalu coba lagi.';
