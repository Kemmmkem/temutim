import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'account_settings_test.dart'
    show openSettings, SettingsAccounts, MemoryNotificationPreferences;

void main() {
  testWidgets('Settings includes the missing Figma availability card', (
    tester,
  ) async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
    await openSettings(
      tester,
      SettingsAccounts(),
      MemoryNotificationPreferences(),
    );
    expect(find.text('Ketersediaan'), findsOneWidget);
    expect(find.text('Terbuka menerima\nundangan lomba'), findsOneWidget);
    expect(find.text('Tidak menerima undangan'), findsOneWidget);
  });
}
