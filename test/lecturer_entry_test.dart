import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/account_session.dart';
import 'package:temutim/services/account_service.dart';

import 'account_ui_test.dart' show LocalAccounts;

const lecturerUser = AccountUser(
  uid: 'lecturer-preview',
  email: 'raka@upi.edu',
  name: 'Pak Raka',
  emailVerified: true,
  isLecturer: true,
);
void main() {
  testWidgets('Verified lecturer can continue to the dedicated Figma Home', (
    tester,
  ) async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: AccountSessionPage(
          service: LocalAccounts(),
          user: lecturerUser,
          preview: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bangun kolaborasi\nbersama mahasiswa.'), findsOneWidget);
    expect(find.text('Kegiatanmu'), findsOneWidget);
    Navigator.of(tester.element(find.text('Kegiatanmu'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Buka Beranda Dosen'), findsOneWidget);
    expect(find.text('Kegiatanmu'), findsNothing);
  });
}
