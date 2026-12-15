import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/widgets/student_navigation.dart';

void main() {
  testWidgets('student navigation exposes a floating invitation shortcut', (
    tester,
  ) async {
    String? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: StudentNavigation(
            selected: 'Beranda',
            onSelected: (value) => selected = value,
            scale: 1,
          ),
        ),
      ),
    );

    final shortcut = find.byKey(const ValueKey('student-floating-invitations'));
    expect(shortcut, findsOneWidget);
    expect(find.bySemanticsLabel('Buka undangan masuk'), findsOneWidget);
    expect(tester.getSize(shortcut).width, tester.getSize(shortcut).height);
    expect(
      find.descendant(of: shortcut, matching: find.byType(ClipOval)),
      findsOneWidget,
    );

    await tester.tap(shortcut);
    await tester.pump();

    expect(selected, 'Undangan');
  });

  testWidgets('pending invitations appear as a numeric badge', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: StudentNavigation(
            selected: 'Beranda',
            onSelected: (_) {},
            scale: 1,
            invitationCount: 3,
          ),
        ),
      ),
    );

    final badge = find.byKey(const ValueKey('student-invitation-badge'));
    expect(badge, findsOneWidget);
    expect(
      find.descendant(of: badge, matching: find.text('3')),
      findsOneWidget,
    );
  });
}
