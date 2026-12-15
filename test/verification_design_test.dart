import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/account_session.dart';
import 'package:temutim/services/email_code_service.dart';

import 'account_ui_test.dart' show LocalAccounts, student;

class TestCodes implements EmailCodeService {
  int sends = 0;
  final verifiedCodes = <String>[];
  Completer<void>? pending;
  @override
  Future<CodeDelivery> send() async {
    sends++;
    return const CodeDelivery();
  }

  @override
  Future<void> verify(String code) async {
    verifiedCodes.add(code);
    if (pending != null) await pending!.future;
  }
}

Future<void> openVerification(
  WidgetTester tester,
  TestCodes codes, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'Manrope'),
      builder: (_, child) => MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: AccountSessionPage(
        service: LocalAccounts(),
        user: student,
        codes: codes,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/temutim/manrope.ttf'));
    await font.load();
  });
  testWidgets(
    'Verifikasi mengikuti header 190 dan panel Figma dengan enam kotak',
    (tester) async {
      await openVerification(tester, TestCodes());
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('verification-panel'))).dy,
        190,
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('verification-panel'))).dx,
        0,
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('verification-email'))),
        const Size(342, 56),
      );
      for (var i = 0; i < 6; i++) {
        expect(find.byKey(ValueKey('verification-digit-$i')), findsOneWidget);
      }
      expect(find.text('Verifikasi emailmu'), findsOneWidget);
      expect(find.text('Kembali ke Masuk'), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('verification-submit'))).dy,
        closeTo(602, 1),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Kode kosong tidak dikirim dan tempel enam angka langsung terisi',
    (tester) async {
      final codes = TestCodes();
      await openVerification(tester, codes);
      await tester.tap(find.text('Verifikasi email'));
      await tester.pump();
      expect(codes.verifiedCodes, isEmpty);
      expect(
        find.text('Masukkan kode 6 digit terlebih dahulu.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey('verification-code-input')),
        '123456',
      );
      await tester.tap(find.text('Verifikasi email'));
      await tester.pumpAndSettle();
      expect(codes.verifiedCodes, ['123456']);
      expect(find.text('Akunmu sudah terverifikasi'), findsOneWidget);
    },
  );
  testWidgets('Verifikasi berhasil menampilkan success hero TemuTim', (
    tester,
  ) async {
    await openVerification(tester, TestCodes());
    await tester.enterText(
      find.byKey(const ValueKey('verification-code-input')),
      '123456',
    );
    await tester.tap(find.text('Verifikasi email'));
    await tester.pump();

    expect(
      find.byKey(const ValueKey('verification-success-hero')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('verification-success-mascot')),
      findsOneWidget,
    );
      expect(find.text('Selamat datang di TemuTim'), findsOneWidget);
      expect(find.text('Kembali ke Masuk dalam 5 detik…'), findsOneWidget);
  });
  testWidgets('Verifikasi berhasil menghitung mundur lalu kembali ke Masuk', (
    tester,
  ) async {
    await openVerification(tester, TestCodes());
    await tester.enterText(
      find.byKey(const ValueKey('verification-code-input')),
      '123456',
    );
    await tester.tap(find.text('Verifikasi email'));
    await tester.pump();
    expect(find.text('Kembali ke Masuk dalam 5 detik…'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
      expect(find.text('Kembali ke Masuk dalam 4 detik…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke TemuTim'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Kembali manual membatalkan countdown sukses', (tester) async {
    await openVerification(tester, TestCodes());
    await tester.enterText(
      find.byKey(const ValueKey('verification-code-input')),
      '123456',
    );
    await tester.tap(find.text('Verifikasi email'));
    await tester.pump();
    await tester.tap(find.text('Kembali ke Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke TemuTim'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Masuk ke TemuTim'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Kirim ulang mempunyai jeda dan tidak mengirim dua kali', (
    tester,
  ) async {
    final codes = TestCodes();
    await openVerification(tester, codes);
    await tester.tap(find.text('Kirim ulang kode'));
    await tester.pump();
    await tester.pump();
    expect(codes.sends, 1);
    expect(find.text('Kirim ulang dalam 60 detik'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Teks besar tetap dapat menggulir ke tombol tanpa overflow', (
    tester,
  ) async {
    await openVerification(tester, TestCodes(), textScale: 1.6);
    await tester.ensureVisible(find.text('Verifikasi email'));
    expect(tester.takeException(), isNull);
  });
}
