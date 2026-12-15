import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_profile.dart';
import 'account_service.dart';

abstract class ProfileRepository {
  Future<StudentProfile?> load(String uid);
  Future<StudentProfile> save(
    AccountUser user,
    StudentProfile data,
    PortfolioSelection? portfolioFile,
    PortfolioSelection? certificateFile,
  );
}

class PreviewProfileRepository implements ProfileRepository {
  final Map<String, StudentProfile> _profiles = {};
  @override
  Future<StudentProfile?> load(String uid) async => _profiles[uid];
  @override
  Future<StudentProfile> save(
    AccountUser user,
    StudentProfile data,
    PortfolioSelection? portfolioFile,
    PortfolioSelection? certificateFile,
  ) async {
    _profiles[user.uid] = data;
    return data;
  }
}

abstract class ProfileDraftStore {
  Future<StudentProfile?> load(String uid);
  Future<void> save(String uid, StudentProfile data);
  Future<void> clear(String uid);
}

class LocalProfileDraftStore implements ProfileDraftStore {
  final _prefs = SharedPreferencesAsync();
  @override
  Future<StudentProfile?> load(String uid) async {
    final value = await _prefs.getString('profile-draft-v1-$uid');
    if (value == null) return null;
    return StudentProfile.fromJson(
      Map<String, dynamic>.from(jsonDecode(value) as Map),
    );
  }

  @override
  Future<void> save(String uid, StudentProfile data) =>
      _prefs.setString('profile-draft-v1-$uid', jsonEncode(data.toDraftJson()));
  @override
  Future<void> clear(String uid) => _prefs.remove('profile-draft-v1-$uid');
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository({required this._client});

  final SupabaseClient _client;

  Future<void> _check(String uid) async {
    final user = _client.auth.currentUser;
    if (user == null ||
        user.id != uid ||
        user.emailConfirmedAt == null ||
        !RegExp(r'^[^\s@]+@(student\.)?upi\.edu$').hasMatch(user.email ?? '')) {
      throw const ProfileProblem(
        'Masuk dan verifikasi email kampusmu terlebih dahulu.',
      );
    }
  }

  @override
  Future<StudentProfile?> load(String uid) async {
    try {
      await _check(uid);
      final row = await _client
          .from('student_profiles')
          .select()
          .eq('user_id', uid)
          .maybeSingle();
      return row == null ? null : StudentProfile.fromDatabaseRow(row);
    } on ProfileProblem {
      rethrow;
    } on PostgrestException catch (error) {
      throw _profilePostgrestProblem(error);
    } on TimeoutException {
      throw const ProfileProblem(
        'Profil belum termuat. Periksa koneksi lalu coba lagi.',
      );
    } catch (_) {
      throw const ProfileProblem(
        'Profil belum dapat dimuat. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<Map<String, dynamic>> _upload(
    String uid,
    String bucket,
    PortfolioSelection file,
  ) async {
    final suffix = List.generate(
      16,
      (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final extension = file.name.contains('.')
        ? file.name.split('.').last
        : 'bin';
    final path = '$uid/$suffix.$extension';
    try {
      await _client.storage
          .from(bucket)
          .uploadBinary(
            path,
            file.bytes,
            fileOptions: FileOptions(
              contentType: file.contentType,
              upsert: false,
            ),
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw ProfileProblem(
        bucket == 'certificates'
            ? 'Sertifikat belum berhasil diunggah. Coba lagi.'
            : 'Portofolio belum berhasil diunggah. Coba lagi.',
      );
    } catch (_) {
      throw ProfileProblem(
        bucket == 'certificates'
            ? 'Sertifikat belum berhasil diunggah. Coba lagi.'
            : 'Portofolio belum berhasil diunggah. Coba lagi.',
      );
    }
    return {
      'bucket': bucket,
      'path': path,
      'name': file.name,
      'size': file.bytes.length,
      'contentType': file.contentType,
    };
  }

  Future<void> _deleteObject(String bucket, Map<String, dynamic>? value) async {
    final path = value?['path'];
    if (path is! String || path.isEmpty) return;
    try {
      await _client.storage.from(bucket).remove([path]);
    } catch (_) {
      // A committed profile keeps the new reference; cleanup can be retried later.
    }
  }

  @override
  Future<StudentProfile> save(
    AccountUser user,
    StudentProfile data,
    PortfolioSelection? portfolioFile,
    PortfolioSelection? certificateFile,
  ) async {
    if (!data.isComplete) {
      throw const ProfileProblem(
        'Lengkapi nama, NIM, prodi, skill, dan minat lombamu.',
      );
    }
    await _check(user.uid);
    final uploaded = <String, Map<String, dynamic>>{};
    try {
      final oldRow = await _client
          .from('student_profiles')
          .select()
          .eq('user_id', user.uid)
          .maybeSingle();
      if (oldRow != null && oldRow['schema_version'] != 1) {
        throw const ProfileProblem('Versi profil ini belum dapat diperbarui.');
      }
      final existing = oldRow == null
          ? null
          : StudentProfile.fromDatabaseRow(oldRow);
      final merged = existing == null ? data : data.mergeDraftOver(existing);
      if (portfolioFile != null) {
        uploaded['portfolio'] = await _upload(
          user.uid,
          'portfolios',
          portfolioFile,
        );
      }
      if (certificateFile != null) {
        uploaded['certificate'] = await _upload(
          user.uid,
          'certificates',
          certificateFile,
        );
      }
      final saved = StudentProfile.fromJson({
        ...merged.toJson(),
        if (uploaded['portfolio'] != null) 'portfolio': uploaded['portfolio'],
        if (uploaded['certificate'] != null)
          'certificate': uploaded['certificate'],
      });
      if (!saved.isComplete) {
        throw const ProfileProblem(
          'Lengkapi nama, NIM, prodi, skill, dan minat lombamu.',
        );
      }
      final revision = (oldRow?['revision'] as num?)?.toInt() ?? 0;
      final payload = {
        ...saved.toDatabaseRow(),
        'user_id': user.uid,
        'revision': revision + 1,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      if (oldRow == null) {
        await _client.from('student_profiles').insert(payload);
      } else {
        final changed = await _client
            .from('student_profiles')
            .update(payload)
            .eq('user_id', user.uid)
            .eq('revision', revision)
            .select('user_id');
        if (changed.isEmpty) {
          throw const ProfileProblem(
            'Profil berubah di perangkat lain. Muat ulang sebelum menyimpan.',
          );
        }
      }
      if (uploaded.containsKey('portfolio')) {
        await _deleteObject(
          'portfolios',
          Map<String, dynamic>.from(oldRow?['portfolio'] as Map? ?? {}),
        );
      }
      if (uploaded.containsKey('certificate')) {
        await _deleteObject(
          'certificates',
          Map<String, dynamic>.from(oldRow?['certificate'] as Map? ?? {}),
        );
      }
      return saved;
    } on ProfileProblem {
      await _cleanupUploaded(uploaded);
      rethrow;
    } on PostgrestException catch (error) {
      await _cleanupUploaded(uploaded);
      throw _profilePostgrestProblem(error);
    } on StorageException {
      await _cleanupUploaded(uploaded);
      throw const ProfileProblem(
        'Lampiran belum berhasil disimpan. Coba lagi atau hapus lampiran.',
      );
    } on TimeoutException {
      // The server may have committed the row but lost the response. Keep the
      // new objects so a late-acknowledged profile cannot point to deleted data.
      throw const ProfileProblem(
        'Simpan belum mendapat konfirmasi. Periksa koneksi lalu coba lagi.',
      );
    } catch (_) {
      // Network failures can happen after a successful server commit.
      throw const ProfileProblem('Profil belum berhasil disimpan. Coba lagi.');
    }
  }

  Future<void> _cleanupUploaded(
    Map<String, Map<String, dynamic>> values,
  ) async {
    await _deleteObject('portfolios', values['portfolio']);
    await _deleteObject('certificates', values['certificate']);
  }
}

ProfileProblem _profilePostgrestProblem(PostgrestException error) =>
    ProfileProblem(switch (error.code) {
      '42501' => 'Akses profil belum diizinkan. Pastikan email terverifikasi dan peran akun sesuai.',
      '23505' when error.message.toLowerCase().contains('nim') =>
        'NIM sudah digunakan akun lain. Periksa kembali NIM-mu.',
      '23505' => 'Data profil bertabrakan dengan data lain. Periksa kembali.',
      '23514' || '22P02' => 'Data profil tidak valid. Periksa kembali isianmu.',
      _ => 'Profil belum berhasil disimpan. Coba lagi.',
    });

String profileError(Object error) {
  if (error is ProfileProblem) return error.message;
  if (error is TimeoutException) {
    return 'Simpan belum mendapat konfirmasi. Periksa koneksi, lalu coba lagi.';
  }
  return 'Profil belum berhasil disimpan. Coba lagi.';
}
