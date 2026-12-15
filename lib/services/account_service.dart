import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/account_role.dart';

import 'supabase_runtime_config.dart';

class AccountUser {
  const AccountUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.emailVerified,
    required this.isLecturer,
    this.isAdmin = false,
    this.nip = '',
    this.verificationProof,
  });
  final String uid;
  final String email;
  final String name;
  final bool emailVerified;
  final bool isLecturer;
  final bool isAdmin;
  final String nip;
  final String? verificationProof;
  AccountRole get role => isAdmin
      ? AccountRole.admin
      : isLecturer
      ? AccountRole.lecturer
      : AccountRole.student;
}

class RegistrationResult {
  const RegistrationResult(this.user, {this.warning});
  final AccountUser user;
  final String? warning;
}

class AccountProblem implements Exception {
  const AccountProblem(this.code, this.message);
  final String code;
  final String message;
}

abstract interface class EmailVerificationStatusService {
  Future<bool> checkEmailVerification(AccountUser user);
}

abstract class AccountService {
  Future<RegistrationResult> registerStudent({
    required String name,
    required String email,
    required String password,
  });
  Future<RegistrationResult> registerLecturer({
    required String name,
    required String nip,
    required String email,
    required String password,
  });
  Future<AccountUser> signIn({
    required String email,
    required String password,
    required bool lecturer,
  });
  Future<AccountUser?> restore();
  Future<AccountUser?> reloadUser();
  Future<void> sendVerification();
  Future<void> resetPassword(String email);
  Future<void> signOut();
}

abstract interface class AdminAccountService {
  Future<AccountUser> signInAdmin({
    required String email,
    required String password,
  });
}

String campusEmail(String input) {
  final email = input.trim().toLowerCase();
  if (!RegExp(r'^[^\s@]+@(student\.)?upi\.edu$').hasMatch(email)) {
    throw const AccountProblem(
      'invalid-email',
      'Gunakan email kampus @upi.edu atau @student.upi.edu.',
    );
  }
  return email;
}

AccountProblem accountProblem(Object error) {
  if (error is AccountProblem) return error;
  if (error is SupabaseConfigurationProblem) {
    return AccountProblem('supabase-config-missing', error.message);
  }
  final code = error is TimeoutException
      ? 'network-request-failed'
      : error is AuthException
      ? error.code ?? error.statusCode ?? 'unknown'
      : error is PostgrestException
      ? error.code ?? 'unknown'
      : 'unknown';
  return AccountProblem(code, switch (code) {
    'wrong-password' ||
    'user-not-found' ||
    'invalid-credential' ||
    'invalid-login-credentials' =>
      'Email atau kata sandi belum cocok. Periksa kembali.',
    'network-request-failed' ||
    'unavailable' ||
    'deadline-exceeded' => 'Periksa koneksi internetmu, lalu coba lagi.',
    'too-many-requests' =>
      'Terlalu banyak percobaan. Tunggu sebentar sebelum mencoba lagi.',
    'user-disabled' => 'Akun ini dinonaktifkan. Hubungi pengelola TemuTim.',
    'email-already-in-use' =>
      'Email sudah digunakan. Masuk atau gunakan pemulihan kata sandi.',
    'weak-password' =>
      'Kata sandi belum memenuhi persyaratan. Gunakan sandi yang lebih kuat.',
    'invalid-email' => 'Gunakan email kampus @upi.edu atau @student.upi.edu.',
    'operation-not-allowed' || 'configuration-not-found' =>
      'Layanan akun belum diaktifkan oleh pengelola TemuTim.',
    'no-app' =>
      'Layanan akun Supabase belum tersambung. Periksa konfigurasi lokal.',
    _ => 'Permintaan belum berhasil. Coba lagi sebentar.',
  });
}
