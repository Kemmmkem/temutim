import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/team_need.dart';

abstract class TeamRepository {
  Future<List<TeamNeed>> load(String uid);
  Future<TeamNeed> save(String uid, TeamNeed need);
}

class FirebaseTeamRepository implements TeamRepository {
  Future<void> _check(String uid) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null ||
        user.uid != uid ||
        !user.emailVerified ||
        !RegExp(r'^[^\s@]+@upi\.edu$').hasMatch(user.email ?? '')) {
      throw const TeamProblem(
        'Masuk dan verifikasi email kampusmu terlebih dahulu.',
      );
    }
    await user.getIdToken(true).timeout(const Duration(seconds: 12));
  }

  @override
  Future<List<TeamNeed>> load(String uid) async {
    try {
      await _check(uid);
      final rows = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('teamNeeds')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 12));
      return rows.docs.map((row) {
        final need = TeamNeed.fromJson(row.data());
        if (!need.isValid || need.competitionId != row.id) {
          throw const TeamProblem('Data kebutuhan tim belum dapat dibuka.');
        }
        return need;
      }).toList();
    } catch (error) {
      throw _problem(error);
    }
  }

  @override
  Future<TeamNeed> save(String uid, TeamNeed need) async {
    if (!need.isValid) {
      throw const TeamProblem('Lengkapi nama tim dan pilih 1–10 skill.');
    }
    try {
      await _check(uid);
      final doc = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('teamNeeds')
          .doc(need.competitionId);
      // A stable owner/competition path makes retries idempotent. Transactions
      // require the server and cannot silently queue an offline success.
      return await FirebaseFirestore.instance.runTransaction<TeamNeed>(
        (tx) async {
          final row = await tx.get(doc);
          if (row.exists && row.data()?['schemaVersion'] != 1) {
            throw const TeamProblem('Versi kebutuhan tim ini belum didukung.');
          }
          final revision = row.exists ? row.data()!['revision'] as int : 0;
          if (revision != need.revision) {
            throw const TeamProblem(
              'Kebutuhan tim berubah di perangkat lain. Muat ulang sebelum menyimpan.',
            );
          }
          final saved = need.withRevision(revision + 1);
          tx.set(doc, {
            ...saved.toJson(),
            'createdAt': row.exists
                ? row.data()!['createdAt']
                : FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          return saved;
        },
        timeout: const Duration(seconds: 20),
        maxAttempts: 3,
      );
    } catch (error) {
      throw _problem(error);
    }
  }

  TeamProblem _problem(Object error) {
    if (error is TeamProblem) return error;
    if (error is FirebaseException && error.code == 'permission-denied') {
      return const TeamProblem(
        'Akses kebutuhan tim belum diizinkan. Aturan Firebase perlu diperbarui. Isianmu tetap ada.',
      );
    }
    return const TeamProblem(
      'Kebutuhan tim belum tersimpan. Periksa koneksi lalu coba lagi. Isianmu tetap ada.',
    );
  }
}

class TeamWorkspace extends ChangeNotifier {
  TeamWorkspace({required this.uid, required this.repository});
  final String uid;
  final TeamRepository repository;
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
    super.dispose();
  }
}
