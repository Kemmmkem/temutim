// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/account_role.dart';
import 'account_service.dart';

class SupabaseAccountService
    implements
        AccountService,
        AdminAccountService,
        EmailVerificationStatusService {
  SupabaseAccountService({
    required SupabaseClient client,
    this.redirectTo = _authCallback,
  }) : _client = client;

  static const _authCallback = 'temutim://auth-callback';
  static const _emailVerificationCallback =
      'https://cbuhcfezsheyixdlzffn.supabase.co/functions/v1/email-verified';

  final SupabaseClient _client;
  final String? redirectTo;
  String? _pendingVerificationEmail;

  AccountUser _account(User user, AccountRole role) => AccountUser(
    uid: user.id,
    email: user.email ?? '',
    name: (user.userMetadata?['full_name'] as String? ?? '').trim(),
    emailVerified: user.emailConfirmedAt != null,
    isLecturer: role == AccountRole.lecturer,
    isAdmin: role == AccountRole.admin,
    nip: role == AccountRole.lecturer
        ? (user.userMetadata?['requested_lecturer_nip'] as String? ?? '')
        : '',
    verificationProof: user.userMetadata?['verification_proof'] as String?,
  );

  String _newVerificationProof() {
    final random = Random.secure();
    return List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<AccountUser> _resolve(User user) async {
    await _completeLecturerEnrollment(user);
    final row = await _client
        .from('app_user_roles')
        .select('role')
        .eq('user_id', user.id)
        .maybeSingle();
    final role = AccountRole.fromDatabaseValue(row?['role']);
    if (role == null) {
      throw const AccountProblem(
        'role-not-provisioned',
        'Peran akun belum tersedia. Hubungi pengelola TemuTim.',
      );
    }
    return _account(user, role);
  }

  Future<void> _completeLecturerEnrollment(User user) async {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final nip = metadata['requested_lecturer_nip'];
    if (nip is! String ||
        !RegExp(r'^\d{18}$').hasMatch(nip) ||
        user.emailConfirmedAt == null) {
      return;
    }
    final currentRole = await _client
        .from('app_user_roles')
        .select('role')
        .eq('user_id', user.id)
        .maybeSingle();
    if (currentRole?['role'] != 'student') return;
    await _client.rpc(
      'enroll_lecturer',
      params: {
        'p_full_name': (metadata['full_name'] as String? ?? '').trim(),
        'p_nip': nip,
      },
    );
  }

  AccountProblem _problem(Object error) {
    if (error is AccountProblem) return error;
    if (error is TimeoutException) {
      return const AccountProblem(
        'network-request-failed',
        'Periksa koneksi internetmu, lalu coba lagi.',
      );
    }
    if (error is AuthException) {
      final code = error.code ?? error.statusCode ?? 'unknown';
      return AccountProblem(code, switch (code) {
        'invalid_credentials' ||
        'invalid_login_credentials' ||
        'user_not_found' =>
          'Email atau kata sandi belum cocok. Periksa kembali.',
        'email_not_confirmed' => 'Verifikasi email kampusmu sebelum masuk.',
        'user_already_exists' || 'email_exists' =>
          'Email sudah digunakan. Masuk atau gunakan pemulihan kata sandi.',
        'weak_password' =>
          'Gunakan kata sandi yang lebih kuat, minimal 8 karakter.',
        'over_email_send_rate_limit' || 'over_request_rate_limit' =>
          'Terlalu banyak permintaan. Tunggu sebentar sebelum mencoba lagi.',
        'network-request-failed' ||
        'request_timeout' => 'Periksa koneksi internetmu, lalu coba lagi.',
        _ => 'Permintaan akun belum berhasil. Coba lagi sebentar.',
      });
    }
    if (error is PostgrestException) {
      final code = error.code ?? 'role-lookup-failed';
      return AccountProblem(
        code,
        code == '42501'
            ? 'Akses akun belum diizinkan. Hubungi pengelola TemuTim.'
            : 'Peran akun belum dapat diperiksa. Coba lagi sebentar.',
      );
    }
    return const AccountProblem(
      'unknown',
      'Permintaan akun belum berhasil. Coba lagi sebentar.',
    );
  }

  @override
  Future<RegistrationResult> registerStudent({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = campusEmail(email);
    final fullName = name.trim();
    if (fullName.isEmpty || fullName.length > 100) {
      throw const AccountProblem('invalid-name', 'Isi nama lengkapmu.');
    }
    if (password.length < 8) {
      throw const AccountProblem(
        'weak-password',
        'Gunakan minimal 8 karakter.',
      );
    }
    try {
      final verificationProof = _newVerificationProof();
      final response = await _client.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: {'full_name': fullName, 'verification_proof': verificationProof},
        emailRedirectTo: _emailVerificationCallback,
      );
      final user = response.user;
      if (user == null) {
        throw const AccountProblem(
          'missing-user',
          'Akun belum dapat dibuat. Coba lagi.',
        );
      }
      _pendingVerificationEmail = user.email ?? normalizedEmail;
      // Signup always requires a fresh server verification before account access.
      return RegistrationResult(
        AccountUser(
          uid: user.id,
          email: user.email ?? normalizedEmail,
          name: fullName,
          emailVerified: false,
          isLecturer: false,
          verificationProof: verificationProof,
        ),
      );
    } catch (error) {
      throw _problem(error);
    }
  }

  @override
  Future<RegistrationResult> registerLecturer({
    required String name,
    required String nip,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = campusEmail(email);
    final fullName = name.trim(), normalizedNip = nip.trim();
    if (fullName.isEmpty || fullName.length > 100) {
      throw const AccountProblem('invalid-name', 'Isi nama lengkapmu.');
    }
    if (!RegExp(r'^\d{18}$').hasMatch(normalizedNip)) {
      throw const AccountProblem('invalid-nip', 'Isi NIP dengan 18 angka.');
    }
    if (password.length < 8) {
      throw const AccountProblem(
        'weak-password',
        'Gunakan minimal 8 karakter.',
      );
    }
    try {
      final verificationProof = _newVerificationProof();
      final response = await _client.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: {
          'full_name': fullName,
          'requested_lecturer_nip': normalizedNip,
          'verification_proof': verificationProof,
        },
        emailRedirectTo: _emailVerificationCallback,
      );
      final user = response.user;
      if (user == null) {
        throw const AccountProblem(
          'missing-user',
          'Akun belum dapat dibuat. Coba lagi.',
        );
      }
      _pendingVerificationEmail = user.email ?? normalizedEmail;
      return RegistrationResult(
        AccountUser(
          uid: user.id,
          email: user.email ?? normalizedEmail,
          name: fullName,
          emailVerified: false,
          isLecturer: true,
          nip: normalizedNip,
          verificationProof: verificationProof,
        ),
      );
    } catch (error) {
      throw _problem(error);
    }
  }

  @override
  Future<AccountUser> signIn({
    required String email,
    required String password,
    required bool lecturer,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: campusEmail(email),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AccountProblem(
          'missing-user',
          'Sesi akun belum tersedia. Coba masuk kembali.',
        );
      }
      if (user.emailConfirmedAt == null) {
        try {
          await _client.auth.signOut();
        } catch (_) {
          // Preserve the access-denial message if the network is unavailable.
        }
        throw const AccountProblem(
          'email_not_confirmed',
          'Verifikasi email kampusmu sebelum masuk.',
        );
      }
      if (lecturer) await _completeLecturerEnrollment(user);
      final account = await _resolve(user);
      if (account.isAdmin || account.isLecturer != lecturer) {
        try {
          await _client.auth.signOut();
        } catch (_) {
          // Preserve the access-denial message if the network is unavailable.
        }
        throw AccountProblem(
          account.isAdmin
              ? 'admin-entry-required'
              : lecturer
              ? 'lecturer-access-required'
              : 'student-access-required',
          account.isAdmin
              ? 'Akun ini memiliki akses Admin. Masuk melalui jalur Admin.'
              : lecturer
              ? 'Akun ini belum memiliki akses dosen. Hubungi pengelola kampus.'
              : 'Akun ini terdaftar sebagai dosen. Masuk melalui jalur Dosen.',
        );
      }
      return account;
    } catch (error) {
      throw _problem(error);
    }
  }

  @override
  Future<AccountUser> signInAdmin({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: campusEmail(email),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AccountProblem(
          'missing-user',
          'Sesi akun belum tersedia. Coba masuk kembali.',
        );
      }
      final account = await _resolve(user);
      if (!account.emailVerified || !account.isAdmin) {
        try {
          await _client.auth.signOut();
        } catch (_) {
          // Preserve the access-denial message if the network is unavailable.
        }
        throw AccountProblem(
          account.emailVerified
              ? 'admin-access-required'
              : 'admin-email-unverified',
          account.emailVerified
              ? 'Akun ini tidak memiliki akses Admin.'
              : 'Email akun Admin harus terverifikasi sebelum dapat digunakan.',
        );
      }
      return account;
    } catch (error) {
      throw _problem(error);
    }
  }

  @override
  Future<bool> checkEmailVerification(AccountUser user) async {
    final proof = user.verificationProof;
    if (proof == null || proof.length != 64) return false;
    try {
      final response = await _client.functions.invoke(
        'email-verification-status',
        body: {'user_id': user.uid, 'email': user.email, 'proof': proof},
      );
      final data = response.data;
      return data is Map && data['verified'] == true;
    } catch (_) {
      throw const AccountProblem(
        'verification-status-unavailable',
        'Status verifikasi belum dapat diperiksa. Coba lagi sebentar.',
      );
    }
  }

  @override
  Future<AccountUser?> restore() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;
      campusEmail(user.email ?? '');
      return await _resolve(user);
    } catch (error) {
      throw _problem(error);
    }
  }

  @override
  Future<AccountUser?> reloadUser() async {
    try {
      if (_client.auth.currentSession == null) return null;
      final response = await _client.auth.getUser();
      final user = response.user;
      if (user == null) return null;
      return await _resolve(user);
    } catch (error) {
      throw _problem(error);
    }
  }

  @override
  Future<void> sendVerification() async {
    try {
      final email =
          _client.auth.currentUser?.email ?? _pendingVerificationEmail;
      if (email == null) {
        throw const AccountProblem(
          'missing-user',
          'Masuk kembali untuk memverifikasi email.',
        );
      }
      await _client.auth.resend(
        type: OtpType.signup,
        email: email,
        emailRedirectTo: _emailVerificationCallback,
      );
    } catch (error) {
      throw _problem(error);
    }
  }

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        campusEmail(email),
        redirectTo: redirectTo,
      );
    } catch (error) {
      throw _problem(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
      _pendingVerificationEmail = null;
    } catch (error) {
      throw _problem(error);
    }
  }
}
