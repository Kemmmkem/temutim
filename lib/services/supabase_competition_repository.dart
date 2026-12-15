import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/competition.dart';
import 'competition_repository.dart';

class SupabaseCompetitionRepository implements CompetitionRepository {
  SupabaseCompetitionRepository({required this._client});

  final SupabaseClient _client;

  @override
  Future<String> uploadPoster({
    required String competitionId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    await _requireCampusUser(admin: true);
    if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
      throw const CompetitionProblem('Poster harus berukuran maksimal 10 MB.');
    }
    final ext = fileName.split('.').last.toLowerCase();
    final contentType = switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => throw const CompetitionProblem('Pilih poster JPG, PNG, atau WebP.'),
    };
    final suffix = List.generate(
      8,
      (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final path = '${_client.auth.currentUser!.id}/$competitionId/$suffix.$ext';
    try {
      await _client.storage
          .from('competition-posters')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: false),
          );
      return path;
    } catch (_) {
      throw const CompetitionProblem('Poster belum dapat diunggah. Coba lagi.');
    }
  }

  @override
  Future<void> deletePoster(String path) async {
    if (path.trim().isEmpty || path.startsWith('http')) return;
    try {
      await _client.storage.from('competition-posters').remove([path]);
    } catch (_) {
      // The competition remains saved even if cleanup of an old poster fails.
    }
  }

  @override
  String newId() => List.generate(
    24,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  Future<void> _requireCampusUser({bool admin = false}) async {
    final user = _client.auth.currentUser;
    if (user == null ||
        user.emailConfirmedAt == null ||
        !RegExp(
          r'^[^\s@]+@(student\.)?upi\.edu$',
          caseSensitive: false,
        ).hasMatch(user.email ?? '')) {
      throw const CompetitionProblem(
        'Masuk dengan akun UPI terverifikasi terlebih dahulu.',
        code: 'auth-required',
      );
    }

    final row = await _client
        .from('app_user_roles')
        .select('role')
        .eq('user_id', user.id)
        .maybeSingle();
    final role = row?['role'];
    if (admin
        ? role != 'admin'
        : !{'student', 'lecturer', 'admin'}.contains(role)) {
      throw CompetitionProblem(
        admin
            ? 'Akses Admin tidak tersedia.'
            : 'Peran akun belum dapat mengakses lomba.',
        code: admin ? 'admin-access-required' : 'role-access-required',
      );
    }
  }

  @override
  Stream<List<Competition>> watchForAdmin() async* {
    await _requireCampusUser(admin: true);
    yield* _client
        .from('competitions')
        .stream(primaryKey: ['id'])
        .order('updated_at', ascending: false)
        .limit(250)
        .map((rows) => rows.map(competitionFromDatabaseRow).toList());
  }

  @override
  Stream<List<Competition>> watchPublished({DateTime? now}) async* {
    await _requireCampusUser();
    final instant = now ?? DateTime.now();
    yield* _client
        .from('competitions')
        .stream(primaryKey: ['id'])
        .eq('status', CompetitionStatus.published.name)
        .order('registration_deadline')
        .limit(100)
        .map(
          (rows) => rows
              .map(competitionFromDatabaseRow)
              .where((item) => item.isVisibleToStudents(instant))
              .toList(),
        );
  }

  @override
  Future<Competition> save(
    Competition value, {
    required int expectedRevision,
  }) async {
    await _requireCampusUser(admin: true);
    final now = DateTime.now();
    if ({
      CompetitionStatus.scheduled,
      CompetitionStatus.published,
    }.contains(value.status)) {
      final errors = value.publicationErrors(now);
      if (errors.isNotEmpty) {
        throw CompetitionProblem(errors.first, code: 'validation-failed');
      }
    }

    try {
      final result = await _client.rpc(
        'save_competition',
        params: {
          'p_value': _competitionPayload(value),
          'p_expected_revision': expectedRevision,
        },
      );
      if (result is! Map) {
        throw const CompetitionProblem('Data lomba belum dapat dibuka.');
      }
      return competitionFromDatabaseRow(Map<String, dynamic>.from(result));
    } on CompetitionProblem {
      rethrow;
    } on PostgrestException catch (error) {
      final code = error.code ?? 'save-failed';
      throw CompetitionProblem(switch (code) {
        '42501' => 'Akses Admin ditolak. Periksa kembali hak akun.',
        '40001' || '23505' =>
          'Data lomba berubah di perangkat lain. Muat ulang sebelum menyimpan.',
        '23514' => _competitionConstraintMessage(error.message),
        '22P02' =>
          'Format tanggal atau data lomba tidak valid. Periksa kembali.',
        _ => 'Data lomba belum dapat disimpan. Periksa koneksi lalu coba lagi.',
      }, code: code);
    } catch (_) {
      throw const CompetitionProblem(
        'Data lomba belum dapat disimpan. Periksa koneksi lalu coba lagi.',
        code: 'offline',
      );
    }
  }
}

String _competitionConstraintMessage(String message) {
  final normalized = message.toLowerCase();
  if (normalized.contains('invalid status transition')) {
    return 'Status lomba saat ini tidak bisa diterbitkan. Muat ulang detail lomba.';
  }
  if (normalized.contains('scheduled publication must be in the future')) {
    return 'Jadwal publikasi harus berada di masa mendatang. '
        'Untuk menerbitkan sekarang, pilih Terbitkan sekarang.';
  }
  if (normalized.contains('competition publication validation failed')) {
    return 'Nama lomba, penyelenggara, kategori, tingkat, deskripsi, '
        'tautan resmi, dan tenggat wajib valid sebelum diterbitkan.';
  }
  if (normalized.contains('registration_url')) {
    return 'Tautan resmi harus berupa URL lengkap yang diawali http:// atau https://.';
  }
  if (normalized.contains('event_end')) {
    return 'Tanggal selesai kegiatan tidak boleh sebelum tanggal mulai.';
  }
  return 'Supabase menolak data lomba. Periksa nama, penyelenggara, deskripsi, tautan, dan tanggalnya.';
}

Competition competitionFromDatabaseRow(Map<String, dynamic> row) {
  DateTime parseDate(Object? value, String field) {
    if (value is! String) {
      throw CompetitionProblem('Data lomba $field tidak valid.');
    }
    try {
      return DateTime.parse(value);
    } on FormatException {
      throw CompetitionProblem('Data lomba $field tidak valid.');
    }
  }

  DateTime? optionalDate(Object? value, String field) =>
      value == null ? null : parseDate(value, field);

  if (row['schema_version'] != 1 ||
      row['id'] is! String ||
      row['revision'] is! int ||
      row['target_audience'] is! List) {
    throw const CompetitionProblem('Data lomba belum dapat dibuka.');
  }
  return Competition(
    id: row['id'] as String,
    schemaVersion: 1,
    title: row['title'] as String? ?? '',
    organizer: row['organizer'] as String? ?? '',
    category: row['category'] as String? ?? '',
    level: row['level'] as String? ?? '',
    description: row['description'] as String? ?? '',
    registrationUrl: row['registration_url'] as String? ?? '',
    posterUrl: row['poster_url'] as String?,
    registrationDeadline: parseDate(
      row['registration_deadline'],
      'registration deadline',
    ),
    eventStart: optionalDate(row['event_start'], 'event start'),
    eventEnd: optionalDate(row['event_end'], 'event end'),
    publicationAt: optionalDate(row['publication_at'], 'publication time'),
    status: CompetitionStatus.parse(row['status']),
    targetAudience: (row['target_audience'] as List).whereType<String>().toList(
      growable: false,
    ),
    creatorUid: row['creator_uid'] as String? ?? '',
    lastEditorUid: row['last_editor_uid'] as String? ?? '',
    createdAt: optionalDate(row['created_at'], 'creation time'),
    updatedAt: optionalDate(row['updated_at'], 'update time'),
    publishedAt: optionalDate(row['published_at'], 'publish time'),
    revision: row['revision'] as int,
  );
}

Map<String, dynamic> _competitionPayload(Competition value) => {
  'id': value.id,
  'schemaVersion': 1,
  'title': value.title.trim(),
  'organizer': value.organizer.trim(),
  'category': value.category,
  'level': value.level,
  'description': value.description.trim(),
  'registrationUrl': value.registrationUrl.trim(),
  'posterUrl': value.posterUrl,
  'registrationDeadline': value.registrationDeadline.toUtc().toIso8601String(),
  'eventStart': value.eventStart?.toUtc().toIso8601String(),
  'eventEnd': value.eventEnd?.toUtc().toIso8601String(),
  'publicationAt': value.publicationAt?.toUtc().toIso8601String(),
  'status': value.status.name,
  'targetAudience': value.targetAudience,
};
