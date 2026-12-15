import 'package:flutter/material.dart';

import 'screens/account_session.dart';
import 'services/account_service.dart';
import 'services/email_code_service.dart';

void main() {
  runApp(const VerificationPreviewApp());
}

class VerificationPreviewApp extends StatelessWidget {
  const VerificationPreviewApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Manrope'),
    home: AccountSessionPage(
      service: _PreviewAccounts(),
      user: _unverifiedStudent,
      codes: _PreviewCodes(),
    ),
  );
}

const _unverifiedStudent = AccountUser(
  uid: 'verification-preview',
  email: 'nadia@upi.edu',
  name: 'Nadia',
  emailVerified: false,
  isLecturer: false,
);

const _verifiedStudent = AccountUser(
  uid: 'verification-preview',
  email: 'nadia@upi.edu',
  name: 'Nadia',
  emailVerified: true,
  isLecturer: false,
);

class _PreviewCodes implements EmailCodeService {
  @override
  Future<CodeDelivery> send() async => const CodeDelivery();

  @override
  Future<void> verify(String code) async {
    if (code != '123456') {
      throw const AccountProblem(
        'invalid-verification-code',
        'Gunakan kode preview 123456.',
      );
    }
  }
}

class _PreviewAccounts implements AccountService {
  @override
  Future<RegistrationResult> registerStudent({
    required String name,
    required String email,
    required String password,
  }) async => const RegistrationResult(_unverifiedStudent);

  @override
  Future<RegistrationResult> registerLecturer({
    required String name,
    required String nip,
    required String email,
    required String password,
  }) async => throw UnimplementedError('Preview verifikasi mahasiswa.');

  @override
  Future<AccountUser> signIn({
    required String email,
    required String password,
    required bool lecturer,
  }) async => _unverifiedStudent;

  @override
  Future<AccountUser?> restore() async => _unverifiedStudent;

  @override
  Future<AccountUser?> reloadUser() async => _verifiedStudent;

  @override
  Future<void> sendVerification() async {}

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> signOut() async {}
}
