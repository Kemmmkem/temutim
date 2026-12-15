import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/team_need.dart';
import '../models/preview_invitations.dart';

abstract class TeamRepository {
  Future<List<TeamNeed>> load(String uid);
  Future<TeamNeed> save(String uid, TeamNeed need);
}

class PreviewTeamRepository implements TeamRepository {
  final Map<String, List<TeamNeed>> _needs = {};
  @override
  Future<List<TeamNeed>> load(String uid) async =>
      List.unmodifiable(_needs[uid] ?? const []);
  @override
  Future<TeamNeed> save(String uid, TeamNeed need) async {
    if (!need.isValid) throw const TeamProblem('Lengkapi kebutuhan tim.');
    final rows = _needs.putIfAbsent(uid, () => []);
    final index = rows.indexWhere(
      (row) => row.competitionId == need.competitionId,
    );
    final saved = need.withRevision(index < 0 ? 1 : rows[index].revision + 1);
    if (index < 0) {
      rows.add(saved);
    } else {
      rows[index] = saved;
    }
    return saved;
  }
}

class SupabaseTeamRepository implements TeamRepository {
  // Named `client` keeps the repository API explicit at call sites.
  // ignore: prefer_initializing_formals
  SupabaseTeamRepository({required SupabaseClient client}) : _client = client;
  final SupabaseClient _client;

  Future<void> _check(String uid) async {
    final user = _client.auth.currentUser;
    if (user == null ||
        user.id != uid ||
        user.emailConfirmedAt == null ||
        !RegExp(r'^[^\s@]+@(student\.)?upi\.edu$').hasMatch(user.email ?? '')) {
      throw const TeamProblem(
        'Masuk dan verifikasi email kampusmu terlebih dahulu.',
      );
    }
  }

  @override
  Future<List<TeamNeed>> load(String uid) async {
    try {
      await _check(uid);
      final rows = await _client
          .from('team_needs')
          .select(
            'id,user_id,competition_id,competition_category,name,creator_role,additional_members,needed_skills,member_skills,revision',
          )
          .eq('user_id', uid)
          .order('updated_at', ascending: false);
      return rows.map(TeamNeed.fromDatabaseRow).where((need) {
        if (!need.isValid) {
          throw const TeamProblem('Data kebutuhan tim belum dapat dibuka.');
        }
        return true;
      }).toList();
    } on TeamProblem {
      rethrow;
    } on PostgrestException catch (error) {
      throw _teamPostgrestProblem(error);
    } on TimeoutException {
      throw const TeamProblem(
        'Kebutuhan tim belum dapat dimuat. Periksa koneksi lalu coba lagi.',
      );
    } catch (_) {
      throw const TeamProblem(
        'Kebutuhan tim belum dapat dimuat. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Future<TeamNeed> save(String uid, TeamNeed need) async {
    if (!need.isValid) {
      throw const TeamProblem('Lengkapi nama tim dan pilih 1–10 skill.');
    }
    try {
      await _check(uid);
      final old = await _client
          .from('team_needs')
          .select('user_id,competition_id,revision')
          .eq('user_id', uid)
          .eq('competition_id', need.competitionId)
          .maybeSingle();
      final revision = (old?['revision'] as num?)?.toInt() ?? 0;
      if (revision != need.revision) {
        throw const TeamProblem(
          'Kebutuhan tim berubah di perangkat lain. Muat ulang sebelum menyimpan.',
        );
      }
      final saved = need.withRevision(revision + 1);
      final payload = {
        ...saved.toDatabaseRow(),
        'user_id': uid,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      String savedId;
      if (old == null) {
        final inserted = await _client
            .from('team_needs')
            .insert(payload)
            .select('id')
            .single();
        savedId = inserted['id'] as String;
      } else {
        final changed = await _client
            .from('team_needs')
            .update(payload)
            .eq('user_id', uid)
            .eq('competition_id', need.competitionId)
            .eq('revision', revision)
            .select('id');
        if (changed.isEmpty) {
          throw const TeamProblem(
            'Kebutuhan tim berubah di perangkat lain. Muat ulang sebelum menyimpan.',
          );
        }
        savedId = changed.first['id'] as String;
      }
      return saved.withIdentity(id: savedId, ownerUserId: uid);
    } on TeamProblem {
      rethrow;
    } on PostgrestException catch (error) {
      throw _teamPostgrestProblem(error);
    } on TimeoutException {
      throw const TeamProblem(
        'Kebutuhan tim belum tersimpan. Periksa koneksi lalu coba lagi. Isianmu tetap ada.',
      );
    } catch (error) {
      throw TeamProblem(
        'Gagal menyimpan kebutuhan tim (${error.runtimeType}). Periksa kolom tabel team_needs dan migrasi terbaru.',
      );
    }
  }
}

TeamProblem _teamPostgrestProblem(
  PostgrestException error,
) => TeamProblem(switch (error.code) {
  '42501' => 'Akses kebutuhan tim belum diizinkan. Periksa sesi akunmu.',
  '23514' || '22P02' => 'Data kebutuhan tim tidak valid. Periksa kembali.',
  '42703' || 'PGRST204' || 'PGRST205' => 'Skema Supabase belum diperbarui. Jalankan migrasi terbaru untuk team_needs.',
  '23505' => 'Kebutuhan tim untuk lomba ini sudah tersimpan. Muat ulang sebelum mengubahnya.',
  _ =>
    'Supabase menolak penyimpanan (kode ${error.code ?? 'tanpa kode'}). Periksa migrasi tabel team_needs.',
});

class TeamWorkspace extends ChangeNotifier {
  TeamWorkspace({
    required this.uid,
    required this.repository,
    this.facultyStudentUid,
  });
  final String? facultyStudentUid;
  final String uid;
  final TeamRepository repository;
  final invitationPreview = InvitationPreviewSession();
  List<TeamNeed> _items = [];
  List<TeamNeed> get items => List.unmodifiable(_items);
  String? error;
  bool loading = false, saving = false, loaded = false, _disposed = false;
  Future<void>? _loading;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load({bool refresh = false}) {
    if (saving) return Future.value();
    if (_loading != null) return _loading!;
    if (loaded && !refresh) return Future.value();
    return _loading = _load();
  }

  Future<void> _load() async {
    loading = true;
    error = null;
    _notify();
    try {
      final result = await repository.load(uid);
      if (!_disposed) {
        _items = result;
        loaded = true;
      }
    } catch (e) {
      if (!_disposed) {
        error = e is TeamProblem
            ? e.message
            : 'Kebutuhan tim belum dapat dimuat. Coba lagi.';
      }
    } finally {
      loading = false;
      _loading = null;
      _notify();
    }
  }

  Future<TeamNeed> save(TeamNeed need) async {
    if (saving || loading) {
      throw const TeamProblem('Tunggu proses sebelumnya selesai.');
    }
    if (!need.isValid) {
      throw const TeamProblem('Lengkapi nama tim dan pilih 1–10 skill.');
    }
    saving = true;
    error = null;
    _notify();
    try {
      final saved = await repository.save(uid, need);
      if (!_disposed) {
        _items = [
          ..._items.where((n) => n.competitionId != saved.competitionId),
          saved,
        ];
      }
      return saved;
    } finally {
      saving = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    invitationPreview.dispose();
    super.dispose();
  }
}
