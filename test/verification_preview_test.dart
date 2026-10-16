import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:temutim/screens/account_session.dart';

import 'account_ui_test.dart' show LocalAccounts, student;
import 'verification_design_test.dart' show TestCodes;

void main() {
  testWidgets('Pratinjau kode enam digit untuk perbandingan Figma', (
    tester,
  ) async {
    final font = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/temutim/manrope.ttf'));
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: RepaintBoundary(
          key: const ValueKey('preview'),
          child: AccountSessionPage(
            service: LocalAccounts(),
            user: student,
            codes: TestCodes(),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final asset in [
        'assets/temutim/brand-mark.png',
        'assets/temutim/robot.png',
      ]) {
        await precacheImage(
          AssetImage(asset),
          tester.element(find.byKey(const ValueKey('preview'))),
        );
      }
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('preview')),
      matchesGoldenFile('previews/verification-code.png'),
    );
  });
}
