import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/student_profile.dart';
import 'account_service.dart';

abstract class ProfileRepository {
  Future<StudentProfile?> load(String uid);
  Future<StudentProfile> save(
    AccountUser user,
    StudentProfile data,
    PortfolioSelection? file,
  );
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

class FirebaseProfileRepository implements ProfileRepository {
  Future<void> _check(String uid) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null ||
        user.uid != uid ||
        !user.emailVerified ||
        !RegExp(r'^[^\s@]+@upi\.edu$').hasMatch(user.email ?? '')) {
      throw const ProfileProblem(
        'Masuk dan verifikasi email kampusmu terlebih dahulu.',
      );
    }
    // Rules use verified claims from the token, not only the local User flag.
    await user.getIdToken(true).timeout(const Duration(seconds: 12));
  }

  @override
  Future<StudentProfile?> load(String uid) async {
    await _check(uid);
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 12));
    return snapshot.exists ? StudentProfile.fromJson(snapshot.data()!) : null;
  }

  @override
  Future<StudentProfile> save(
    AccountUser user,
    StudentProfile data,
    PortfolioSelection? file,
  ) async {
    await _check(user.uid);
    if (!data.isComplete) {
      throw const ProfileProblem(
        'Lengkapi nama, NIM, prodi, skill, dan minat lombamu.',
      );
    }
    final doc = FirebaseFirestore.instance.collection('users').doc(user.uid);
    // Check Firestore access before attempting an optional upload.
    final beforeUpload = await doc
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 12));
    if (beforeUpload.exists && beforeUpload.data()?['schemaVersion'] != 1) {
      throw const ProfileProblem('Versi profil ini belum dapat diperbarui.');
    }
    Map<String, dynamic>? uploadedPortfolio;
    if (file != null) {
      final suffix = List.generate(
        16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      final ref = FirebaseStorage.instance.ref(
        'portfolios/${user.uid}/$suffix',
      );
      final task = ref.putData(
        file.bytes,
        SettableMetadata(contentType: file.contentType),
      );
      try {
        await task.timeout(
          const Duration(seconds: 60),
          onTimeout: () async {
            await task.cancel();
            throw TimeoutException('upload');
          },
        );
      } catch (error) {
        throw const ProfileProblem(
          'Portofolio belum berhasil diunggah. Coba lagi, atau simpan tanpa file terlebih dahulu.',
        );
      }
      uploadedPortfolio = {
        'path': ref.fullPath,
        'name': file.name,
        'size': file.bytes.length,
        'contentType': file.contentType,
      };
    }
    try {
      return await FirebaseFirestore.instance.runTransaction<StudentProfile>(
        (tx) async {
          final existing = await tx.get(doc);
          if (existing.exists && existing.data()?['schemaVersion'] != 1) {
            throw const ProfileProblem(
              'Versi profil ini belum dapat diperbarui.',
            );
          }
          // Re-read and merge on every transaction attempt. A failed page load
          // must never turn unseen optional server data into empty form values.
          final merged = existing.exists
              ? data.mergeDraftOver(StudentProfile.fromJson(existing.data()!))
              : data;
          final saved = StudentProfile.fromJson({
            ...merged.toJson(),
            'portfolio': ?uploadedPortfolio,
          });
          if (!saved.isComplete) {
            throw const ProfileProblem(
              'Lengkapi nama, NIM, prodi, skill, dan minat lombamu.',
            );
          }
          tx.set(doc, {
            ...saved.toJson(),
            'createdAt':
                existing.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          return saved;
        },
        timeout: const Duration(seconds: 15),
        maxAttempts: 2,
      );
    } catch (error) {
      // A failed reply may follow a committed write. Keep the private object
      // rather than risk deleting a file referenced by an acknowledged-late profile.
      rethrow;
    }
  }
}

String profileError(Object error) {
  if (error is ProfileProblem) return error.message;
  if (error is TimeoutException) {
    return 'Simpan belum mendapat konfirmasi. Periksa koneksi, lalu coba lagi.';
  }
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' || 'failed-precondition' || 'not-found' => 'Profil belum dapat disimpan. Hubungi pengelola TemuTim atau coba lagi nanti.',
      'unavailable' ||
      'network-request-failed' => 'Periksa koneksi internetmu, lalu coba lagi.',
      _ => 'Profil belum berhasil disimpan. Coba lagi.',
    };
  }
  return 'Profil belum berhasil disimpan. Coba lagi.';
}
