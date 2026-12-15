import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/main.dart';
import 'package:temutim/screens/onboarding.dart';

Future<void> nextToRoles(WidgetTester tester) async {
  for (var i = 0; i < 2; i++) {
    await tester.ensureVisible(find.text('Lanjut'));
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.text('Mulai'));
  await tester.tap(find.text('Mulai'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/temutim/manrope.ttf'));
    await loader.load();
  });
  testWidgets(
    'Onboarding sesuai acuan: hero, teks tengah, indikator, Lanjut dan Masuk',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: const OnboardingPage(),
        ),
      );
      expect(find.text('Lanjut'), findsOneWidget);
      expect(find.textContaining('Sudah punya akun?'), findsOneWidget);
      expect(find.text('Ilustrasi fitur · data dummy'), findsNothing);
      expect(find.byKey(const ValueKey('page-dot-0')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('onboarding-hero'))).height,
        closeTo(436, 0.1),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('onboarding-search-mascot'))),
        const Size(260, 286),
      );
      expect(find.text('Nadia · Riset'), findsNothing);
      expect(find.text('Temukan anggota\nyang tepat.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Pembuka tiga detik, tiga perkenalan, pilihan peran dan kembali',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      expect(find.text('Mulai dalam 3 detik'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Mulai dalam 2 detik'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Mulai dalam 1 detik'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await nextToRoles(tester);
      for (final role in ['Mahasiswa', 'Dosen']) {
        await tester.ensureVisible(find.text(role));
        await tester.tap(find.text(role));
        await tester.pumpAndSettle();
        expect(
          find.text(
            role == 'Dosen' ? 'Daftar sebagai dosen' : 'Daftar TemuTim',
          ),
          findsOneWidget,
        );
        await tester.ensureVisible(find.byTooltip('Kembali'));
        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.byTooltip('Kembali'));
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(
        find.text('Undang kandidat.\nBangun tim bersama.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Tautan Masuk membuka pilihan peran untuk masuk', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: const OnboardingPage(),
      ),
    );
    await tester.ensureVisible(find.textContaining('Sudah punya akun?'));
    await tester.tap(find.textContaining('Sudah punya akun?'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk sebagai'), findsOneWidget);
  });

  testWidgets('Layar kecil dan teks besar tetap bisa menjalankan alur', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: const OnboardingPage(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await nextToRoles(tester);
    expect(find.text('Pilih peranmu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Menutup pembuka membatalkan perpindahan otomatis', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpWidget(const MaterialApp(home: Text('Ditutup')));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Ditutup'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Panel putih pilihan peran memenuhi layar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: const OnboardingPage(),
      ),
    );
    await nextToRoles(tester);
    expect(
      tester.getBottomRight(find.byKey(const ValueKey('role-content'))).dy,
      greaterThanOrEqualTo(844),
    );
  });
}
