import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/widgets/student_navigation.dart';

void main() {
  testWidgets('floating shortcut does not add height to navigation', (
    tester,
  ) async {
    Future<double> navigationHeight({required bool showShortcut}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudentNavigation(
              selected: 'Profil',
              onSelected: (_) {},
              scale: 1,
              showInvitationShortcut: showShortcut,
            ),
          ),
        ),
      );
      return tester.getSize(find.byType(StudentNavigation)).height;
    }

    expect(await navigationHeight(showShortcut: true), 76);
    expect(await navigationHeight(showShortcut: false), 76);
  });
}
