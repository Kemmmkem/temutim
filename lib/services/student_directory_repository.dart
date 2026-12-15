// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_directory.dart';

class DirectoryProblem implements Exception {
  const DirectoryProblem(this.message);
  final String message;
}

class DirectoryPage {
  const DirectoryPage({
    required this.entries,
    required this.nextCursor,
    required this.hasMore,
  });
  final List<StudentDirectoryEntry> entries;
  final String? nextCursor;
  final bool hasMore;
}

abstract class StudentDirectoryRepository {
  Future<StudentDirectoryEntry?> loadOwn(String uid);
  Future<void> publish(StudentDirectoryEntry entry);
  Future<void> setActive(String uid, bool active);
  Future<DirectoryPage> findEligible({String? cursor});
  Stream<DirectoryPage> watchEligible({int limit = 20});
}

class SupabaseStudentDirectoryRepository implements StudentDirectoryRepository {
  SupabaseStudentDirectoryRepository({required SupabaseClient client})
    : _client = client;
  final SupabaseClient _client;

  Future<void> _check([String? uid]) async {
    final user = _client.auth.currentUser;
    if (user == null ||
        (uid != null && user.id != uid) ||
        user.emailConfirmedAt == null ||
        !RegExp(r'^[^\s@]+@(student\.)?upi\.edu$').hasMatch(user.email ?? '')) {
      throw const DirectoryProblem(
        'Masuk dengan akun UPI terverifikasi terlebih dahulu.',
      );
    }
  }

  @override
  Future<StudentDirectoryEntry?> loadOwn(String uid) async {
    try {
      await _check(uid);
      final row = await _client
          .from('student_readiness')
          .select()
          .eq('user_id', uid)
          .maybeSingle();
      if (row == null) return null;
      return StudentDirectoryEntry.fromReadinessRow({...row, 'user_id': uid});
    } on DirectoryProblem {
      rethrow;
    } on PostgrestException catch (error) {
      throw _directoryPostgrestProblem(error);
    } catch (_) {
      throw const DirectoryProblem(
        'Kesiapan kegiatan belum dapat dimuat. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Future<void> publish(StudentDirectoryEntry entry) async {
    try {
      if (!entry.isValid) {
        throw const DirectoryProblem('Lengkapi kesiapan kegiatanmu.');
      }
      await _check(entry.uid);
      await _client.from('student_readiness').upsert({
        ...entry.toDatabaseRow(),
        'user_id': entry.uid,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id');
    } on DirectoryProblem {
      rethrow;
    } on PostgrestException catch (error) {
      throw _directoryPostgrestProblem(error);
    } catch (_) {
      throw const DirectoryProblem(
        'Kesiapan kegiatan belum dapat disimpan. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Future<void> setActive(String uid, bool active) async {
    try {
      await _check(uid);
      final changed = await _client
          .from('student_readiness')
          .update({
            'active': active,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('user_id', uid)
          .select('user_id');
      if (changed.isEmpty) {
        throw const DirectoryProblem(
          'Lengkapi kesiapan kegiatan sebelum mengaktifkannya.',
        );
      }
    } on DirectoryProblem {
      rethrow;
    } on PostgrestException catch (error) {
      throw _directoryPostgrestProblem(error);
    } catch (_) {
      throw const DirectoryProblem(
        'Status kesiapan kegiatan belum dapat diperbarui. Coba lagi.',
      );
    }
  }

  static StudentDirectoryEntry _decodeDirectory(Map<String, dynamic> row) {
    final entry = StudentDirectoryEntry.fromDirectoryRow(row);
    if (!entry.isValid) {
      throw const DirectoryProblem('Data kesiapan kegiatan tidak valid.');
    }
    return entry;
  }

  @override
  Future<DirectoryPage> findEligible({String? cursor}) async {
    try {
      await _check();
      var query = _client.from('student_directory').select().eq('active', true);
      if (cursor != null) query = query.gt('user_id', cursor);
      final rows = await query.order('user_id').limit(20);
      final entries = rows.map(_decodeDirectory).toList();
      return DirectoryPage(
        entries: entries,
        nextCursor: entries.isEmpty ? null : entries.last.uid,
        hasMore: entries.length == 20,
      );
    } on DirectoryProblem {
      rethrow;
    } on PostgrestException catch (error) {
      throw _directoryPostgrestProblem(error);
    } catch (_) {
      throw const DirectoryProblem(
        'Rekomendasi belum dapat dimuat. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Stream<DirectoryPage> watchEligible({int limit = 20}) async* {
    if (limit < 1 || limit > 100) {
      throw const DirectoryProblem('Batas rekomendasi tidak valid.');
    }
    await _check();
    try {
      await for (final rows
          in _client
              .from('student_directory')
              .stream(primaryKey: ['user_id'])
              .eq('active', true)
              .order('user_id')
              .limit(limit)) {
        final entries = rows.map(_decodeDirectory).toList();
        yield DirectoryPage(
          entries: entries,
          nextCursor: entries.isEmpty ? null : entries.last.uid,
          hasMore: entries.length == limit,
        );
      }
    } on DirectoryProblem {
      rethrow;
    } on PostgrestException catch (error) {
      throw _directoryPostgrestProblem(error);
    } catch (_) {
      throw const DirectoryProblem('Koneksi rekomendasi terputus. Coba lagi.');
    }
  }
}

DirectoryProblem _directoryPostgrestProblem(
  PostgrestException error,
) => DirectoryProblem(switch (error.code) {
  '42501' =>
    'Akses kesiapan kegiatan belum diizinkan. Pastikan emailmu terverifikasi.',
  '23514' || '22P02' => 'Data kesiapan kegiatan tidak valid. Periksa isianmu.',
  _ => 'Kesiapan kegiatan belum dapat disambungkan. Periksa koneksi lalu coba lagi.',
});
