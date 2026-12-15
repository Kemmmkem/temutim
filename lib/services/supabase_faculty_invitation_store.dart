// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/activity_membership.dart';
import '../models/faculty_invitation.dart';
import 'faculty_invitation_store.dart';

class SupabaseFacultyInvitationStore implements FacultyInvitationStore {
  SupabaseFacultyInvitationStore({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  Future<void> _check(String uid, {required String role}) async {
    final user = _client.auth.currentUser;
    if (user == null ||
        user.id != uid ||
        user.emailConfirmedAt == null ||
        !RegExp(
          r'^[^\s@]+@(student\.)?upi\.edu$',
          caseSensitive: false,
        ).hasMatch(user.email ?? '')) {
      throw const FacultyInvitationProblem(
        'Masuk dengan akun UPI terverifikasi terlebih dahulu.',
      );
    }
    final row = await _client
        .from('app_user_roles')
        .select('role')
        .eq('user_id', uid)
        .maybeSingle();
    if (row?['role'] != role && row?['role'] != 'admin') {
      throw const FacultyInvitationProblem('Akses undangan tidak tersedia.');
    }
  }

  @override
  Future<FacultyInvitation> send({
    required String lecturerUid,
    required String studentUid,
    required String activityId,
    required int expectedRevision,
    required int roleIndex,
    required String message,
  }) async {
    if (studentUid.trim().isEmpty || activityId.trim().isEmpty) {
      throw const FacultyInvitationProblem('Tujuan undangan belum tersedia.');
    }
    if (message.trim().isEmpty || message.runes.length > 1000) {
      throw const FacultyInvitationProblem(
        'Pesan undangan harus 1–1000 karakter.',
      );
    }
    try {
      await _check(lecturerUid, role: 'lecturer');
      final id = facultyInvitationId(lecturerUid, activityId, studentUid);
      await _client.rpc(
        'send_faculty_invitation',
        params: {
          'p_activity_id': activityId,
          'p_expected_revision': expectedRevision,
          'p_student_user_id': studentUid,
          'p_role_index': roleIndex,
          'p_message': message.trim(),
          'p_invitation_id': id,
        },
      );
      final row = await _client
          .from('faculty_invitations')
          .select()
          .eq('id', id)
          .single();
      return facultyInvitationFromDatabaseRow(row);
    } catch (error) {
      if (error is FacultyInvitationProblem) rethrow;
      if (error is PostgrestException && error.code == '40001') {
        throw const FacultyInvitationProblem(
          'Kebutuhan kegiatan berubah. Muat ulang sebelum mengundang.',
        );
      }
      throw const FacultyInvitationProblem(
        'Undangan belum dapat disimpan. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Stream<List<FacultyInvitation>> watchSent(
    String lecturerUid, {
    int limit = 100,
  }) => _watch('lecturer_user_id', lecturerUid, limit, role: 'lecturer');

  @override
  Stream<List<FacultyInvitation>> watchIncoming(
    String studentUid, {
    int limit = 100,
  }) => _watch('student_user_id', studentUid, limit, role: 'student');

  Stream<List<FacultyInvitation>> _watch(
    String field,
    String uid,
    int limit, {
    required String role,
  }) async* {
    try {
      await _check(uid, role: role);
      yield* _client
          .from('faculty_invitations')
          .stream(primaryKey: ['id'])
          .eq(field, uid)
          .order('created_at', ascending: false)
          .limit(limit)
          .map((rows) => rows.map(facultyInvitationFromDatabaseRow).toList());
    } catch (error) {
      if (error is FacultyInvitationProblem) rethrow;
      throw const FacultyInvitationProblem(
        'Undangan belum dapat disambungkan. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Future<FacultyInvitation> decide({
    required String invitationId,
    required String studentUid,
    required FacultyDecision decision,
  }) async {
    if (decision == FacultyDecision.pending) {
      throw const FacultyInvitationProblem('Pilih Terima atau Tolak.');
    }
    try {
      await _check(studentUid, role: 'student');
      await _client.rpc(
        'decide_faculty_invitation',
        params: {'p_invitation_id': invitationId, 'p_decision': decision.name},
      );
      final row = await _client
          .from('faculty_invitations')
          .select()
          .eq('id', invitationId)
          .single();
      return facultyInvitationFromDatabaseRow(row);
    } catch (error) {
      if (error is FacultyInvitationProblem) rethrow;
      throw const FacultyInvitationProblem(
        'Keputusan undangan belum tersimpan. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Stream<List<ActivityMembership>> watchMemberships(
    String lecturerUid,
    String activityId,
  ) async* {
    try {
      await _check(lecturerUid, role: 'lecturer');
      yield* _client
          .from('activity_memberships')
          .stream(primaryKey: ['activity_id', 'student_user_id'])
          .eq('activity_id', activityId)
          .order('joined_at')
          .map((rows) => rows.map(_membershipFromRow).toList());
    } catch (error) {
      if (error is FacultyInvitationProblem) rethrow;
      throw const FacultyInvitationProblem(
        'Anggota kegiatan belum dapat dimuat. Coba lagi.',
      );
    }
  }
}

FacultyInvitation facultyInvitationFromDatabaseRow(Map<String, dynamic> row) {
  final snapshot = Map<String, dynamic>.from(row['activity_snapshot'] as Map);
  final dates = <String, dynamic>{
    ...snapshot,
    'startDate': _date(snapshot['startDate']),
    'endDate': _date(snapshot['endDate']),
    'createdAt': DateTime.parse(snapshot['createdAt'] as String).toUtc(),
    'updatedAt': DateTime.parse(snapshot['updatedAt'] as String).toUtc(),
  };
  final json = <String, dynamic>{
    'schemaVersion': 1,
    'lecturerUid': row['lecturer_user_id'],
    'studentUid': row['student_user_id'],
    'lecturerName': row['lecturer_name'] ?? 'Dosen',
    'studentName': row['student_name'] ?? 'Mahasiswa',
    'activityId': row['activity_id'],
    'activityRevision': row['activity_revision'],
    'roleIndex': row['role_index'],
    'message': row['message'],
    'activitySnapshot': dates,
    'status': row['status'],
    'createdAt': DateTime.parse(row['created_at'] as String).toUtc(),
    'updatedAt': DateTime.parse(row['updated_at'] as String).toUtc(),
  };
  return FacultyInvitation.fromJson(row['id'] as String, json);
}

ActivityMembership _membershipFromRow(Map<String, dynamic> row) {
  final membership = ActivityMembership(
    invitationId: row['invitation_id'] as String,
    studentUid: row['student_user_id'] as String,
    studentName: row['student_name'] as String,
    roleIndex: row['role_index'] as int,
    position: row['position'] as int,
    joinedAt: DateTime.parse(row['joined_at'] as String).toUtc(),
  );
  if (!membership.isValid) {
    throw const FormatException('Keanggotaan tidak valid.');
  }
  return membership;
}

DateTime _date(Object? value) {
  final parts = (value as String).split('-').map(int.parse).toList();
  return DateTime.utc(parts[0], parts[1], parts[2]);
}
