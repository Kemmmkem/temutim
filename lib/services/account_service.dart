import 'package:firebase_auth/firebase_auth.dart';

class AccountUser {
  const AccountUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.emailVerified,
    required this.isLecturer,
  });
  final String uid;
  final String email;
  final String name;
  final bool emailVerified;
  final bool isLecturer;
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

abstract class AccountService {
  Future<RegistrationResult> registerStudent({
    required String name,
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

String campusEmail(String input) {
  final email = input.trim().toLowerCase();
  if (!RegExp(r'^[^\s@]+@upi\.edu$').hasMatch(email)) {
    throw const AccountProblem(
      'invalid-email',
      'Gunakan email kampus @upi.edu.',
    );
  }
  return email;
}

AccountProblem accountProblem(Object error) {
  if (error is AccountProblem) return error;
  final code = error is FirebaseException ? error.code : 'unknown';
  return AccountProblem(code, switch (code) {
    'wrong-password' ||
    'user-not-found' ||
    'invalid-credential' ||
    'invalid-login-credentials' =>
      'Email atau kata sandi belum cocok. Periksa kembali.',
    'network-request-failed' => 'Periksa koneksi internetmu, lalu coba lagi.',
    'too-many-requests' =>
      'Terlalu banyak percobaan. Tunggu sebentar sebelum mencoba lagi.',
    'user-disabled' => 'Akun ini dinonaktifkan. Hubungi pengelola TemuTim.',
    'email-already-in-use' =>
      'Email sudah digunakan. Masuk atau gunakan pemulihan kata sandi.',
    'weak-password' =>
      'Kata sandi belum memenuhi persyaratan. Gunakan sandi yang lebih kuat.',
    'invalid-email' => 'Gunakan email kampus @upi.edu.',
    'operation-not-allowed' || 'configuration-not-found' =>
      'Layanan akun belum diaktifkan oleh pengelola TemuTim.',
    'no-app' =>
      'Layanan akun belum tersambung. Konfigurasi Firebase perlu dilengkapi.',
    _ => 'Permintaan belum berhasil. Coba lagi sebentar.',
  });
}

class FirebaseAccountService implements AccountService {
  FirebaseAccountService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  AccountUser _user(User user, {Map<String, dynamic>? claims}) => AccountUser(
    uid: user.uid,
    email: user.email ?? '',
    name: user.displayName ?? '',
    emailVerified: user.emailVerified,
    isLecturer:
        claims?['role'] == 'dosen' ||
        claims?['role'] == 'lecturer' ||
        claims?['lecturer'] == true,
  );

  @override
  Future<RegistrationResult> registerStudent({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = campusEmail(email);
    if (name.trim().isEmpty) {
      throw const AccountProblem('invalid-name', 'Isi nama lengkapmu.');
    }
    if (password.length < 8) {
      throw const AccountProblem(
        'weak-password',
        'Gunakan minimal 8 karakter.',
      );
    }
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AccountProblem(
          'missing-user',
          'Sesi akun belum tersedia. Coba masuk kembali.',
        );
      }
      String? warning;
      try {
        await user.updateDisplayName(name.trim());
      } catch (_) {
        // Account creation already succeeded. Do not report it as failed or create it twice.
        warning = 'Akun sudah dibuat, tetapi nama belum tersimpan. Nama bisa dilengkapi nanti.';
      }
      return RegistrationResult(
        _user(_auth.currentUser ?? user),
        warning: warning,
      );
    } catch (error) {
      throw accountProblem(error);
    }
  }

  @override
  Future<AccountUser> signIn({
    required String email,
    required String password,
    required bool lecturer,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: campusEmail(email),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AccountProblem(
          'missing-user',
          'Sesi akun belum tersedia. Coba masuk kembali.',
        );
      }
      AccountUser account;
      try {
        account = _user(user, claims: (await user.getIdTokenResult()).claims);
      } catch (error) {
        await _auth.signOut();
        rethrow;
      }
      if (lecturer && !account.isLecturer) {
        await _auth.signOut();
        throw const AccountProblem(
          'lecturer-access-required',
          'Akun ini belum memiliki akses dosen. Gunakan jalur mahasiswa atau hubungi pengelola.',
        );
      }
      return account;
    } catch (error) {
      throw accountProblem(error);
    }
  }

  @override
  Future<AccountUser?> restore() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;
      campusEmail(user.email ?? '');
      return _user(user, claims: (await user.getIdTokenResult()).claims);
    } catch (error) {
      throw accountProblem(error);
    }
  }

  @override
  Future<AccountUser?> reloadUser() async {
    try {
      await _auth.currentUser?.reload();
      final user = _auth.currentUser;
      if (user == null) return null;
      return _user(user, claims: (await user.getIdTokenResult(true)).claims);
    } catch (error) {
      throw accountProblem(error);
    }
  }

  @override
  Future<void> sendVerification() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw const AccountProblem(
          'missing-user',
          'Masuk kembali untuk memverifikasi email.',
        );
      }
      if (user.emailVerified) return;
      await _auth.setLanguageCode('id');
      await user.sendEmailVerification();
    } catch (error) {
      throw accountProblem(error);
    }
  }

  @override
  Future<void> resetPassword(String email) async {
    try {
      final normalizedEmail = campusEmail(email);
      await _auth.setLanguageCode('id');
      await _auth.sendPasswordResetEmail(email: normalizedEmail);
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') throw accountProblem(error);
    } catch (error) {
      throw accountProblem(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (error) {
      throw accountProblem(error);
    }
  }
}
