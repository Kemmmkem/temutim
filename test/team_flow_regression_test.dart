import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'student_home_test.dart' show openHome;

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets('Bentuk Tim opens the editable needs form from full detail', (
    tester,
  ) async {
    await openHome(tester);
    await tester.ensureVisible(
      find.byKey(const ValueKey('home-detail-Business')),
    );
    await tester.tap(find.byKey(const ValueKey('home-detail-Business')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bentuk Tim'));
    await tester.pumpAndSettle();
    expect(find.text('Bangun timmu.'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Nama tim kamu'), findsOneWidget);
    expect(find.text('Simpan kebutuhan'), findsOneWidget);
  });
}
