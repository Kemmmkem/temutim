import 'support/memory_availability_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/student_area.dart';
import 'package:temutim/screens/my_profile_page.dart';
import 'package:temutim/screens/account_entry.dart';

import 'account_settings_test.dart'
    show SettingsAccounts, MemoryNotificationPreferences, openSettings;
import 'profile_test.dart' show MemoryProfiles, MemoryDrafts, profileUser;
import 'student_home_test.dart' show completeProfile;

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets('Successful signout removes every private student route', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final accounts = SettingsAccounts()..savedUser = profileUser;
    final profiles = MemoryProfiles()..value = completeProfile;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: StudentAreaPage(preview: true,
          user: profileUser,
          repository: profiles,
          drafts: MemoryDrafts(),
          accounts: accounts,
          notificationPreferences: MemoryNotificationPreferences(),
          availability: MemoryAvailabilityStore(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-Profil')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pengaturan akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, keluar'));
    await tester.pumpAndSettle();
    expect(accounts.signOutCalls, 1);
    expect(find.byType(StudentAreaPage, skipOffstage: false), findsNothing);
    expect(find.byType(AccountEntryPage), findsOneWidget);
    expect(profiles.saves, 0);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(StudentAreaPage, skipOffstage: false), findsNothing);
  });
  testWidgets(
    'Recovery error keeps its address; old send callbacks cannot resend after success',
    (tester) async {
      final accounts = SettingsAccounts()..resetFailure = true;
      await openSettings(tester, accounts, MemoryNotificationPreferences());
      await tester.tap(find.byKey(const ValueKey('settings-password')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kirim tautan reset'));
      await tester.pumpAndSettle();
      expect(
        find.text('Periksa koneksi internetmu, lalu coba lagi.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('settings-recovery-email')),
            )
            .controller!
            .text,
        profileUser.email,
      );
      accounts.resetFailure = false;
      final send = tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Kirim tautan reset'),
          )
          .onPressed!;
      send();
      await tester.pumpAndSettle();
      expect(find.text('Periksa emailmu'), findsOneWidget);
      expect(accounts.resetCalls, 2);
      send();
      await tester.pumpAndSettle();
      expect(accounts.resetCalls, 2);
    },
  );
  testWidgets('Profile header with both icons remains usable at large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var opens = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.8)),
          child: child!,
        ),
        home: MyProfilePage(
          profile: completeProfile,
          user: profileUser,
          onEdit: () {},
          onNavigate: (_) {},
          onInvitations: () {},
          onSettings: () => opens++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Pengaturan akun'));
    await tester.pumpAndSettle();
    expect(opens, 1);
  });
}
