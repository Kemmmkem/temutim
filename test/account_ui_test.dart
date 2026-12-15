import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/account_entry.dart';
import 'package:temutim/screens/account_session.dart';
import 'package:temutim/screens/account_startup.dart';
import 'package:temutim/services/account_service.dart';

const student = AccountUser(
  uid: 'local-test',
  email: 'nadia@upi.edu',
  name: 'Nadia',
  emailVerified: false,
  isLecturer: false,
);

class LocalAccounts implements AccountService {
  int calls = 0;
  int verificationCalls = 0;
  int reloads = 0;
  bool fail = false;
  bool restoreFailure = false;
  AccountUser? savedUser;
  int restores = 0;
  Completer<AccountUser>? pending;
  String? password;
  @override
  Future<RegistrationResult> registerLecturer({
    required String name,
    required String nip,
    required String email,
    required String password,
  }) async => throw UnimplementedError('Inject a lecturer-registration fake.');
  @override
  Future<AccountUser> signIn({
    required String email,
    required String password,
    required bool lecturer,
  }) async {
    calls++;
    this.password = password;
    if (fail) {
      throw const AccountProblem(
        'network-request-failed',
        'Periksa koneksi internetmu, lalu coba lagi.',
      );
    }
    return pending == null ? student : pending!.future;
  }

  @override
  Future<RegistrationResult> registerStudent({
    required String name,
    required String email,
    required String password,
  }) async {
    calls++;
    this.password = password;
    return const RegistrationResult(student);
  }

  @override
  Future<void> sendVerification() async {
    verificationCalls++;
  }

  @override
  Future<AccountUser?> reloadUser() async {
    reloads++;
    return const AccountUser(
      uid: 'local-test',
      email: 'nadia@upi.edu',
      name: 'Nadia',
      emailVerified: true,
      isLecturer: false,
    );
  }

  @override
  Future<AccountUser?> restore() async {
    restores++;
    if (restoreFailure) {
      throw const AccountProblem(
        'network-request-failed',
        'Periksa koneksi internetmu, lalu coba lagi.',
      );
    }
    return savedUser;
  }

  @override
  Future<void> resetPassword(String email) async {}
  @override
  Future<void> signOut() async {
    savedUser = null;
  }
}

Future<void> login(WidgetTester tester, LocalAccounts service) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'Manrope'),
      home: AccountEntryPage(
        role: 'Mahasiswa',
        register: false,
        service: service,
      ),
    ),
  );
  await tester.enterText(
    find.byKey(const ValueKey('account-Email kampus')),
    'nadia@upi.edu',
  );
  await tester.enterText(
    find.byKey(const ValueKey('account-Kata sandi')),
    ' sandi123 ',
  );
  await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/temutim/manrope.ttf'));
    await font.load();
  });
  testWidgets('startup shows setup guidance when Supabase config is missing', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AccountStartupPage()));
    await tester.pumpAndSettle();

    expect(find.text('Sesi akun belum dapat dibuka.'), findsOneWidget);
    expect(find.textContaining('SUPABASE_URL'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Sesi akun belum dapat dibuka.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Sesi tersimpan dibuka saat mulai dan keluar kembali ke pembuka',
    (tester) async {
      final service = LocalAccounts()..savedUser = student;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: AccountStartupPage(service: service),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Verifikasi emailmu'), findsOneWidget);
      expect(service.restores, 1);
      await tester.ensureVisible(find.text('Kembali ke Masuk'));
      await tester.tap(find.text('Kembali ke Masuk'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Masuk ke TemuTim'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Pemulihan sesi gagal dapat dicoba ulang tanpa membuat akun', (
    tester,
  ) async {
    final service = LocalAccounts()..restoreFailure = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: AccountStartupPage(service: service),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sesi akun belum dapat dibuka.'), findsOneWidget);
    service.restoreFailure = false;
    service.savedUser = student;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(service.restores, 2);
    expect(service.calls, 0);
    expect(find.text('Verifikasi emailmu'), findsOneWidget);
  });
  testWidgets(
    'Pengiriman berulang tidak menggandakan permintaan dan kata sandi dibersihkan setelah masuk',
    (tester) async {
      final service = LocalAccounts()..pending = Completer<AccountUser>();
      await login(tester, service);
      final button = find.widgetWithText(FilledButton, 'Masuk');
      await tester.tap(button);
      await tester.tap(button);
      await tester.pump();
      expect(service.calls, 1);
      expect(service.password, ' sandi123 ');
      expect(find.text('Memproses…'), findsOneWidget);
      service.pending!.complete(student);
      await tester.pumpAndSettle();
      expect(find.text('Verifikasi emailmu'), findsOneWidget);
      await tester.ensureVisible(find.text('Kembali ke Masuk'));
      await tester.tap(find.text('Kembali ke Masuk'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('account-Kata sandi')),
            )
            .controller!
            .text,
        isEmpty,
      );
    },
  );

  testWidgets(
    'Gagal masuk tetap di formulir dengan pesan yang bisa dicoba ulang',
    (tester) async {
      final service = LocalAccounts()..fail = true;
      await login(tester, service);
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Periksa koneksi'), findsOneWidget);
      expect(find.byType(AccountSessionPage), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Masuk'))
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets(
    'Daftar berhasil mengirim satu tautan dan verifikasi memeriksa ulang layanan',
    (tester) async {
      final service = LocalAccounts();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: AccountSessionPage(
            service: service,
            user: student,
            sendVerificationOnOpen: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(service.verificationCalls, 1);
      expect(find.text('Kirim ulang dalam 60 detik'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('verification-submit')),
      );
      await tester.tap(find.byKey(const ValueKey('verification-submit')));
      await tester.pumpAndSettle();
      expect(service.reloads, 1);
      expect(find.text('Akunmu sudah terverifikasi'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Sesi terverifikasi tidak menawarkan kirim ulang verifikasi', (
    tester,
  ) async {
    const verified = AccountUser(
      uid: 'test',
      email: 'nadia@upi.edu',
      name: 'Nadia',
      emailVerified: true,
      isLecturer: false,
    );
    final service = LocalAccounts();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: AccountSessionPage(
          service: service,
          user: verified,
          sendVerificationOnOpen: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(service.verificationCalls, 0);
    expect(find.text('Sudah verifikasi'), findsNothing);
  });
}
