import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/faculty_invitation.dart';
import '../models/lecturer_activity.dart';
import '../services/faculty_invitation_store.dart';
import '../services/supabase_faculty_invitation_store.dart';
import '../screens/student_activity_page.dart';
import 'lecturer_ui.dart';
import 'student_navigation.dart';

class FacultyInvitationList extends StatefulWidget {
  const FacultyInvitationList({
    super.key,
    required this.uid,
    required this.lecturer,
    this.store,
  });
  final String uid;
  final bool lecturer;
  final FacultyInvitationStore? store;
  @override
  State<FacultyInvitationList> createState() => _FacultyInvitationListState();
}

class _FacultyInvitationListState extends State<FacultyInvitationList> {
  late FacultyInvitationStore _store;
  StreamSubscription<List<FacultyInvitation>>? _subscription;
  List<FacultyInvitation> _rows = [];
  String? _error, _deciding;
  bool _loading = true;
  int _generation = 0;
  int _limit = 100;
  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(covariant FacultyInvitationList old) {
    super.didUpdateWidget(old);
    if (old.uid != widget.uid ||
        old.store != widget.store ||
        old.lecturer != widget.lecturer) {
      _bind();
    }
  }

  void _bind() {
    _subscription?.cancel();
    final generation = ++_generation;
    _store =
        widget.store ??
        SupabaseFacultyInvitationStore(client: Supabase.instance.client);
    _rows = [];
    _loading = true;
    _error = null;
    _deciding = null;
    _subscription =
        (widget.lecturer
                ? _store.watchSent(widget.uid, limit: _limit)
                : _store.watchIncoming(widget.uid, limit: _limit))
            .listen(
              (rows) {
                if (mounted && generation == _generation) {
                  setState(() {
                    _rows = rows;
                    _loading = false;
                    _error = null;
                  });
                }
              },
              onError: (Object e) {
                if (mounted && generation == _generation) {
                  setState(() {
                    _loading = false;
                    _error = e is FacultyInvitationProblem
                        ? e.message
                        : 'Undangan belum dapat dimuat. Coba lagi.';
                  });
                }
              },
            );
  }

  @override
  void dispose() {
    _generation++;
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _decide(
    FacultyInvitation invitation,
    FacultyDecision decision,
  ) async {
    if (_deciding != null) return;
    final generation = _generation;
    setState(() {
      _deciding = invitation.id;
      _error = null;
    });
    try {
      final confirmed = await _store.decide(
        invitationId: invitation.id,
        studentUid: widget.uid,
        decision: decision,
      );
      if (mounted && generation == _generation) {
        setState(
          () => _rows = _rows
              .map((row) => row.id == confirmed.id ? confirmed : row)
              .toList(),
        );
      }
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = e is FacultyInvitationProblem
              ? e.message
              : 'Keputusan belum terkonfirmasi. Coba lagi.',
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _deciding = null);
      }
    }
  }

  Future<void> _open(FacultyInvitation row) async {
    final destination = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => StudentActivityPage(invitation: row)),
    );
    if (mounted && destination != null) Navigator.pop(context, destination);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_loading)
        const Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator()),
        ),
      if (_error != null) ...[
        Text(_error!, style: lecturerText(13, 20, color: homeRed)),
        TextButton(
          onPressed: () => setState(_bind),
          child: const Text('Muat ulang undangan'),
        ),
      ],
      if (!_loading && _error == null && _rows.isEmpty)
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            border: Border.all(color: homeBorder),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              const Icon(Icons.mail_outline_rounded, size: 36, color: homeRed),
              const SizedBox(height: 12),
              Text(
                widget.lecturer
                    ? 'Belum ada undangan terkirim'
                    : 'Belum ada undangan dosen',
                style: lecturerText(18, 26, weight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                widget.lecturer
                    ? 'Pilih mahasiswa dari rekomendasi kegiatan untuk mengirim undangan.'
                    : 'Undangan dari dosen akan muncul di sini.',
                textAlign: TextAlign.center,
                style: lecturerText(13, 20, color: homeMuted),
              ),
            ],
          ),
        ),
      for (final row in _rows)
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: homeCardDecoration(large: true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: homePink,
                    foregroundColor: homeRed,
                    child: Text(
                      (widget.lecturer ? row.studentName : row.lecturerName)
                          .trim()
                          .characters
                          .first
                          .toUpperCase(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.lecturer ? row.studentName : row.lecturerName,
                          style: lecturerText(16, 24, weight: FontWeight.w600),
                        ),
                        Text(
                          widget.lecturer ? 'Mahasiswa UPI' : 'Dosen UPI',
                          style: lecturerText(12, 18, color: homeMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                widget.lecturer
                    ? 'Diundang untuk kegiatan'
                    : 'Mengundangmu ke kegiatan',
                style: lecturerText(12, 18, color: homeMuted),
              ),
              const SizedBox(height: 4),
              Text(
                row.activity.title,
                style: lecturerText(20, 28, weight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(row.activity.kind.label, style: lecturerText(14, 22)),
              const SizedBox(height: 10),
              Text(row.activity.description, style: lecturerText(14, 22)),
              const SizedBox(height: 8),
              Text(
                row.activity.period,
                style: lecturerText(12, 18, color: homeMuted),
              ),
              Text(
                '${row.activity.hoursPerWeek} jam/minggu · ${row.activity.workMode}',
                style: lecturerText(12, 18, color: homeMuted),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  backgroundColor: homePink,
                  side: BorderSide.none,
                  label: Text(
                    'Peranmu · ${row.role.title}',
                    style: lecturerText(12, 18, color: homeRed),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(row.message, style: lecturerText(14, 22, color: homeMuted)),
              const SizedBox(height: 16),
              Text(
                '${activityDate(row.createdAt.toLocal())} · ${row.createdAt.toLocal().hour.toString().padLeft(2, '0')}:${row.createdAt.toLocal().minute.toString().padLeft(2, '0')}',
                style: lecturerText(12, 18, color: homeMuted),
              ),
              const SizedBox(height: 16),
              if (!widget.lecturer && row.status == FacultyDecision.pending)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _deciding != null
                            ? null
                            : () => _decide(row, FacultyDecision.rejected),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _deciding != null
                            ? null
                            : () => _decide(row, FacultyDecision.accepted),
                        style: FilledButton.styleFrom(
                          backgroundColor: homeRed,
                          minimumSize: const Size(0, 48),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          _deciding == row.id ? 'Menyimpan…' : 'Terima',
                        ),
                      ),
                    ),
                  ],
                )
              else
                Text(
                  switch (row.status) {
                    FacultyDecision.pending => 'Menunggu jawaban',
                    FacultyDecision.accepted =>
                      'Undangan diterima · posisi terisi',
                    FacultyDecision.rejected => 'Undangan ditolak',
                  },
                  style: lecturerText(
                    14,
                    22,
                    color: row.status == FacultyDecision.accepted
                        ? const Color(0xff16865a)
                        : homeMuted,
                    weight: FontWeight.w600,
                  ),
                ),
              if (!widget.lecturer && row.status == FacultyDecision.accepted)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: FilledButton(
                    onPressed: () => _open(row),
                    style: FilledButton.styleFrom(backgroundColor: homeRed),
                    child: const Text('Lihat kegiatan'),
                  ),
                ),
            ],
          ),
        ),
      if (!_loading && _error == null && _rows.length >= _limit)
        TextButton(
          onPressed: () => setState(() {
            _limit += 100;
            _bind();
          }),
          child: const Text('Muat undangan lebih lama'),
        ),
    ],
  );
}
