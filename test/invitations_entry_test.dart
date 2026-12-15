import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:temutim/models/preview_invitations.dart';
import 'package:temutim/screens/invitations_page.dart';

import 'student_home_test.dart' show openHome;

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Home mail opens the full invitation page with the three Figma tabs',
    (tester) async {
      final session = InvitationPreviewSession();
      addTearDown(session.dispose);
      await openHome(
        tester,
        onInvitations: () {
          final context = tester.element(
            find.byKey(const ValueKey('student-navigation')),
          );
          Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => InvitationsPage(session: session),
            ),
          );
        },
      );
      await tester.tap(
        find.byKey(const ValueKey('student-floating-invitations')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Terkirim'), findsOneWidget);
      expect(find.text('Dosen'), findsOneWidget);
      expect(find.text('Undangan'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
    },
  );
}
