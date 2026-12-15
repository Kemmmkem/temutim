import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/account_entry.dart';
import 'package:temutim/screens/lecturer_home_page.dart';
import 'package:temutim/screens/profile_page.dart';
import 'package:temutim/services/account_service.dart';

import 'account_ui_test.dart' show LocalAccounts;

class RegisteringLecturer extends LocalAccounts {
  int lecturerCreates = 0, studentCreates = 0;
  String? nip;
  bool verified = false;
  AccountUser get account => AccountUser(
    uid: 'new-faculty',
    email: 'raka@upi.edu',
    name: 'Raka',
    nip: nip ?? '',
    emailVerified: verified,
    isLecturer: true,
  );
  @override
  Future<RegistrationResult> registerLecturer({
    required String name,
    required String nip,
    required String email,
    required String password,
  }) async {
    lecturerCreates++;
    this.nip = nip;
    return RegistrationResult(account);
  }

  @override
  Future<RegistrationResult> registerStudent({
    required String name,
    required String email,
    required String password,
  }) async {
    studentCreates++;
    throw StateError('Dosen must never enter student registration');
  }

  @override
  Future<AccountUser?> reloadUser() async {
    verified = true;
    return account;
  }

  @override
  Future<AccountUser> signIn({
    required String email,
    required String password,
    required bool lecturer,
  }) async {
    verified = true;
    return account;
  }
}

Future<void> fill(WidgetTester t) async {
  for (final entry in {
    'Nama lengkap': 'Raka',
    'NIP': '198001012005011001',
    'Email kampus': 'raka@upi.edu',
    'Kata sandi': 'sandi123',
  }.entries) {
    final f = find.byKey(ValueKey('account-${entry.key}'));
    await t.ensureVisible(f);
    await t.enterText(f, entry.value);
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Dosen can switch from login to registration with required NIP', (
    t,
  ) async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
    await t.pumpWidget(
      MaterialApp(
        home: AccountEntryPage(
          role: 'Dosen',
          register: false,
          service: LocalAccounts(),
        ),
      ),
    );
    final register = find.text('Belum punya akun? Daftar');
    await t.ensureVisible(register);
    await t.tap(register);
    await t.pumpAndSettle();
    expect(find.text('Daftar sebagai dosen'), findsOneWidget);
    expect(find.byKey(const ValueKey('account-NIP')), findsOneWidget);
    expect(find.byKey(const ValueKey('account-NIM')), findsNothing);
  });
  testWidgets(
    'Signup verifies email and goes directly Home with no student profiling',
    (t) async {
      final service = RegisteringLecturer();
      await t.pumpWidget(
        MaterialApp(
          home: AccountEntryPage(
            role: 'Dosen',
            register: true,
            service: service,
            preview: true,
          ),
        ),
      );
      await fill(t);
      await t.ensureVisible(find.text('Buat akun'));
      final create = t
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Buat akun'))
          .onPressed!;
      create();
      create();
      await t.pumpAndSettle();
      expect(service.lecturerCreates, 1);
      expect(service.studentCreates, 0);
      expect(service.nip, '198001012005011001');
      // Registrasi Supabase sudah mengirim tautan verifikasi. Halaman sesi
      // tidak boleh mengirim tautan kedua saat dibuka dari alur registrasi.
      expect(service.verificationCalls, 0);
      expect(find.byType(LecturerHomePage), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('verification-submit')));
      await t.tap(find.byKey(const ValueKey('verification-submit')));
      await t.pumpAndSettle();
      expect(find.byType(LecturerHomePage), findsOneWidget);
      expect(find.byType(ProfilePage), findsNothing);
    },
  );
  testWidgets(
    'Dosen registration validates NIP and remains reachable on small screen',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final service = RegisteringLecturer();
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: AccountEntryPage(
            role: 'Dosen',
            register: true,
            service: service,
          ),
        ),
      );
      await fill(t);
      await t.enterText(find.byKey(const ValueKey('account-NIP')), '123');
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Buat akun'));
      await t.tap(find.text('Buat akun'));
      await t.pumpAndSettle();
      expect(service.lecturerCreates, 0);
      expect(find.text('Isi NIP dengan 18 angka.'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
