import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/account_session.dart';
import 'package:temutim/services/account_service.dart';

import 'account_ui_test.dart' show LocalAccounts;

void main() {
  testWidgets('Verified student can continue to complete their profile', (
    tester,
  ) async {
    final font = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/temutim/manrope.ttf'));
    await font.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: AccountSessionPage(
          service: LocalAccounts(),
          user: const AccountUser(
            uid: 'test-student',
            email: 'nadia@upi.edu',
            name: 'Nadia',
            emailVerified: true,
            isLecturer: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lengkapi profil'), findsOneWidget);
    await tester.ensureVisible(find.text('Lengkapi profil'));
    await tester.tap(find.text('Lengkapi profil'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Skill dan minatmu membantu tim\nmenemukan anggota yang sesuai.',
      ),
      findsOneWidget,
    );
    expect(find.text('Nadia'), findsOneWidget);
  });
}
