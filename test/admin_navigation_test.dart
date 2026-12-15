import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/admin/admin_navigation.dart';

void main() {
  testWidgets('admin navigation contains three destinations without Kelola', (
    tester,
  ) async {
    int? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: AdminNavigation(
            selectedIndex: 0,
            onSelected: (index) => selected = index,
          ),
        ),
      ),
    );

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Kelola'), findsNothing);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('admin-nav-Laporan')));
    expect(selected, 1);

    await tester.tap(find.byKey(const ValueKey('admin-nav-Profil')));
    expect(selected, 2);
  });
}
