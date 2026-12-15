import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/account_startup.dart';

import 'account_ui_test.dart' show LocalAccounts;

void main() {
  testWidgets('openLogin langsung membuka halaman Masuk saat sesi kosong', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AccountStartupPage(
          service: LocalAccounts(),
          openLogin: true,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Masuk ke TemuTim'), findsOneWidget);
    expect(find.text('Daftar'), findsNothing);
  });
}
