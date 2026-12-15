import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/role_choice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/temutim/manrope.ttf'));
    await loader.load();
  });

  for (final login in [false, true]) {
    for (final role in ['Mahasiswa', 'Dosen']) {
      testWidgets(
        '${login ? 'Masuk' : 'Mulai'}: satu ketukan $role langsung membuka form akun',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(fontFamily: 'Manrope'),
              home: RoleChoicePage(loginMode: login),
            ),
          );
          await tester.ensureVisible(find.text(role));
          await tester.tap(find.text(role));
          await tester.pumpAndSettle();
          final title = role == 'Dosen'
              ? (login ? 'Masuk sebagai dosen' : 'Daftar sebagai dosen')
              : login
              ? 'Masuk ke TemuTim'
              : 'Daftar TemuTim';
          expect(find.text(title), findsOneWidget);
          expect(find.text('Email kampus'), findsOneWidget);
          expect(find.text('Kata sandi'), findsOneWidget);
          await tester.ensureVisible(find.byTooltip('Kembali'));
          await tester.tap(find.byTooltip('Kembali'));
          await tester.pumpAndSettle();
          expect(
            find.text(login ? 'Masuk sebagai' : 'Pilih peranmu'),
            findsOneWidget,
          );
          expect(find.byIcon(Icons.radio_button_unchecked), findsNothing);
          expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('Pilihan peran memakai proporsi acuan dan panah navigasi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: const RoleChoicePage(),
      ),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('role-header'))).height,
      closeTo(300, 0.1),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('role-Mahasiswa'))),
      const Size(342, 140),
    );
    expect(find.byKey(const ValueKey('role-arrow-Mahasiswa')), findsOneWidget);
    expect(find.byKey(const ValueKey('role-arrow-Dosen')), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked), findsNothing);
  });

  testWidgets('Ketukan berulang tidak menggandakan halaman akun', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: const RoleChoicePage(),
      ),
    );
    await tester.ensureVisible(find.text('Mahasiswa'));
    final position = tester.getCenter(find.text('Mahasiswa'));
    await tester.tapAt(position);
    await tester.tapAt(position);
    await tester.pumpAndSettle();
    expect(find.text('Daftar TemuTim'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Kembali'));
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih peranmu'), findsOneWidget);
  });

  testWidgets('Layar daftar menyediakan jalur masuk Admin tanpa registrasi', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: const RoleChoicePage(),
      ),
    );
    await tester.ensureVisible(find.byKey(const ValueKey('admin-login-entry')));
    await tester.tap(find.byKey(const ValueKey('admin-login-entry')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk sebagai admin'), findsOneWidget);
    expect(find.text('Daftar sebagai admin'), findsNothing);
    expect(find.text('Email kampus'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);
  });

  testWidgets(
    'Kartu dan form tetap bisa dibuka di layar kecil dengan teks besar',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: const RoleChoicePage(),
        ),
      );
      await tester.ensureVisible(find.text('Dosen'));
      await tester.tap(find.text('Dosen'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar sebagai dosen'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
