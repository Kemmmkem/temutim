import 'support/memory_availability_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/account_settings_page.dart';
import 'package:temutim/services/notification_preferences.dart';

import 'account_settings_test.dart'
    show SettingsAccounts, MemoryNotificationPreferences;
import 'profile_test.dart' show profileUser;
import 'student_home_test.dart' show completeProfile;

void main() {
  testWidgets(
    'Figma settings with on/off switches, logout confirmation and recovery',
    (tester) async {
      await (FontLoader(
        'Manrope',
      )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final prefs = MemoryNotificationPreferences()
        ..values[profileUser.uid] = const NotificationPreferences();
      final accounts = SettingsAccounts();
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('settings-preview'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'Manrope'),
            home: AccountSettingsPage(
              user: profileUser,
              profile: completeProfile,
              accounts: accounts,
              preferences: prefs,
              availability: MemoryAvailabilityStore(),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        for (final asset in [
          'detail-back',
          'settings-settings',
          'settings-userround',
          'settings-keyround',
          'settings-mail',
          'settings-calendardays',
          'settings-chevronright',
          'robot',
          'brand-mark',
          'settings-mailcheck',
        ]) {
          await precacheImage(
            AssetImage('assets/temutim/$asset.png'),
            tester.element(find.byType(AccountSettingsPage)),
          );
        }
      });
      await tester.pumpAndSettle();
      final frame = find.byKey(const ValueKey('settings-preview'));
      await expectLater(frame, matchesGoldenFile('previews/settings-on.png'));
      await tester.ensureVisible(
        find.byKey(const ValueKey('settings-invitations')),
      );
      await tester.tap(find.byKey(const ValueKey('settings-invitations')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('settings-deadlines')),
      );
      await tester.tap(find.byKey(const ValueKey('settings-deadlines')));
      await tester.pumpAndSettle();
      await expectLater(frame, matchesGoldenFile('previews/settings-off.png'));
      await tester.tap(find.text('Keluar akun'));
      await tester.pumpAndSettle();
      await expectLater(
        frame,
        matchesGoldenFile('previews/settings-logout.png'),
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('settings-password')));
      await tester.tap(find.byKey(const ValueKey('settings-password')));
      await tester.pumpAndSettle();
      await expectLater(
        frame,
        matchesGoldenFile('previews/settings-recovery.png'),
      );
      await tester.tap(find.text('Kirim tautan reset'));
      await tester.pumpAndSettle();
      await expectLater(
        frame,
        matchesGoldenFile('previews/settings-recovery-confirmed.png'),
      );
      expect(accounts.resetCalls, 1);
      expect(accounts.signOutCalls, 0);
    },
  );
}
