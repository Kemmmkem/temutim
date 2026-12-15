// ignore_for_file: prefer_initializing_formals

import 'dart:convert';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/lecturer_activity.dart';
import 'lecturer_activity_repository.dart';

class SupabaseLecturerActivityRepository
    implements RealtimeLecturerActivityRepository {
  SupabaseLecturerActivityRepository({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  @override
  String newId() {
    final random = Random.secure();
    return List<int>.generate(
      24,
      (_) => random.nextInt(256),
    ).map((value) => value.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<void> _check(String uid) async {
    final user = _client.auth.currentUser;
    if (user == null ||
        user.id != uid ||
        user.emailConfirmedAt == null ||
        !RegExp(
          r'^[^\s@]+@(student\.)?upi\.edu$',
          caseSensitive: false,
        ).hasMatch(user.email ?? '')) {
      throw const ActivityProblem(
        'Masuk dan verifikasi email kampusmu terlebih dahulu.',
      );
    }
    final role = await _client
        .from('app_user_roles')
        .select('role')
        .eq('user_id', uid)
        .maybeSingle();
    if (role?['role'] != 'lecturer' && role?['role'] != 'admin') {
      throw const ActivityProblem('Akses kegiatan dosen tidak tersedia.');
    }
  }

  @override
  Future<List<LecturerActivity>> load(String uid) async {
    try {
      await _check(uid);
      final rows = await _client
          .from('lecturer_activities')
          .select()
          .eq('lecturer_user_id', uid)
          .order('updated_at', ascending: false)
          .limit(100);
      return rows.map((row) => lecturerActivityFromDatabaseRow(row)).toList();
    } catch (error) {
      if (error is ActivityProblem) rethrow;
      throw const ActivityProblem(
        'Kegiatan belum dapat dimuat. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Stream<List<LecturerActivity>> watch(String uid) async* {
    await _check(uid);
    yield* _client
        .from('lecturer_activities')
        .stream(primaryKey: ['id'])
        .eq('lecturer_user_id', uid)
        .order('updated_at', ascending: false)
        .limit(100)
        .map(
          (rows) =>
              rows.map((row) => lecturerActivityFromDatabaseRow(row)).toList(),
        );
  }

  @override
  Future<LecturerActivity> save(String uid, LecturerActivity value) async {
    if (!value.isValid) {
      throw const ActivityProblem(
        'Lengkapi detail, jumlah mahasiswa dan jadwal kegiatan.',
      );
    }
    if (activityDay(value.startDate).isBefore(activityDay(DateTime.now()))) {
      throw const ActivityProblem(
        'Tanggal mulai sudah lewat. Pilih tanggal kegiatan yang baru.',
      );
    }
    try {
      await _check(uid);
      final json = value.content.map((key, item) {
        if (item is DateTime) {
          return MapEntry(key, item.toIso8601String().split('T').first);
        }
        return MapEntry(key, item);
      });
      await _client.rpc(
        'save_lecturer_activity',
        params: {
          'p_activity': {'id': value.id, ...json},
          'p_expected_revision': value.revision,
        },
      );
      final row = await _client
          .from('lecturer_activities')
          .select()
          .eq('id', value.id)
          .single();
      return lecturerActivityFromDatabaseRow(row);
    } catch (error) {
      if (error is ActivityProblem) rethrow;
      if (error is PostgrestException && error.code == '40001') {
        throw const ActivityProblem(
          'Kegiatan berubah di perangkat lain. Muat ulang sebelum menyimpan.',
        );
      }
      throw const ActivityProblem(
        'Kegiatan belum dapat disimpan. Periksa koneksi lalu coba lagi.',
      );
    }
  }
}

LecturerActivity lecturerActivityFromDatabaseRow(Map<String, dynamic> row) {
  try {
    final roleData = row['roles'];
    final activity = LecturerActivity(
      id: row['id'] as String,
      kind: ActivityKind.parse(row['type'] as String),
      title: row['title'] as String,
      description: row['description'] as String,
      studentCount: row['student_count'] as int,
      startDate: _databaseDate(row['start_date'] as String),
      endDate: row['end_date'] == null
          ? null
          : _databaseDate(row['end_date'] as String),
      hoursPerWeek: row['hours_per_week'] as int,
      workMode: row['work_mode'] as String,
      revision: row['revision'] as int,
      createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toUtc(),
      roleGroups: roleData == null
          ? null
          : (roleData as List)
                .asMap()
                .entries
                .map(
                  (entry) => ActivityRole.fromMap(
                    Map<String, dynamic>.from(entry.value as Map),
                    entry.key,
                  ),
                )
                .toList(),
    );
    final schemaVersion = row['schema_version'] as int;
    if (!activity.isValid ||
        activity.revision < 1 ||
        ![1, 2, 3].contains(schemaVersion) ||
        (schemaVersion == 1 && row['role_ids'] is! List)) {
      throw const FormatException();
    }
    if (schemaVersion == 1) {
      final roleIds = List<String>.from(row['role_ids'] as List);
      if (jsonEncode(roleIds) !=
          jsonEncode(activity.roles.map((r) => r.id).toList())) {
        throw const FormatException();
      }
    }
    return activity;
  } catch (_) {
    throw const ActivityProblem(
      'Data kegiatan belum dapat dibuka. Muat ulang atau hubungi pengelola.',
    );
  }
}

DateTime _databaseDate(String value) {
  final parts = value.split('-').map(int.parse).toList();
  if (parts.length != 3) throw const FormatException();
  return DateTime.utc(parts[0], parts[1], parts[2]);
}
