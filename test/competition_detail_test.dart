import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/competition_preview.dart';
import 'package:temutim/screens/competition_detail_page.dart';

import 'student_home_test.dart' show openHome;

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Full detail scrolls while action stays fixed, and the form opens without creating a team',
    (tester) async {
      await openHome(tester);
      await tester.ensureVisible(
        find.byKey(const ValueKey('home-detail-Business')),
      );
      await tester.tap(find.byKey(const ValueKey('home-detail-Business')));
      await tester.pumpAndSettle();
      expect(find.byType(CompetitionDetailPage), findsOneWidget);
      expect(find.text('Batas daftar'), findsOneWidget);
      expect(find.text('3–5 anggota'), findsOneWidget);
      final before = tester.getTopLeft(
        find.byKey(const ValueKey('detail-create-team')),
      );
      await tester.drag(
        find.byKey(const ValueKey('detail-scroll')),
        const Offset(0, -1300),
      );
      await tester.pumpAndSettle();
      expect(find.text('Analisis bisnis'), findsOneWidget);
      expect(find.text('Mulai dari kebutuhan tim'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('detail-create-team'))),
        before,
      );
      await tester.tap(find.text('Bentuk Tim'));
      await tester.pumpAndSettle();
      expect(find.text('Bangun timmu.'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Nama tim kamu'), findsOneWidget);
      expect(find.text('Simpan kebutuhan'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali ke Detail Lomba'));
      await tester.pumpAndSettle();
      expect(find.byType(CompetitionDetailPage), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada tim'), findsOneWidget);
    },
  );
  testWidgets(
    'Detail profile navigation returns through Home without leaving a covering route',
    (tester) async {
      var opens = 0;
      await openHome(tester, onProfile: () => opens++);
      await tester.ensureVisible(
        find.byKey(const ValueKey('home-detail-Business')),
      );
      await tester.tap(find.byKey(const ValueKey('home-detail-Business')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Profil')));
      await tester.pumpAndSettle();
      expect(opens, 1);
      expect(find.byType(CompetitionDetailPage), findsNothing);
    },
  );
  testWidgets(
    'Research detail uses its own content and remains usable with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 700),
              textScaler: TextScaler.linear(1.6),
            ),
            child: CompetitionDetailPage(competition: competitionPreviews[2]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2–3 anggota'), findsOneWidget);
      expect(find.text('5 Des 2026'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('detail-scroll')),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      expect(find.text('Penulisan'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(find.text('Bentuk Tim').hitTestable(), findsOneWidget);
    },
  );
}
