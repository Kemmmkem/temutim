import 'support/memory_availability_store.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/account_entry.dart';
import 'package:temutim/screens/account_settings_page.dart';
import 'package:temutim/screens/my_profile_page.dart';
import 'package:temutim/screens/password_recovery_page.dart';
import 'package:temutim/screens/student_area.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/notification_preferences.dart';

import 'account_ui_test.dart' show LocalAccounts;
import 'profile_test.dart' show MemoryProfiles, MemoryDrafts, profileUser;
import 'student_home_test.dart' show completeProfile;

class SettingsAccounts extends LocalAccounts {
  int resetCalls = 0, signOutCalls = 0;
  String? resetAddress;
  Completer<void>? resetPending, signOutPending;
  bool resetFailure = false, signOutFailure = false;
  @override
  Future<void> resetPassword(String email) async {
    resetCalls++;
    resetAddress = email;
    if (resetPending != null) await resetPending!.future;
    if (resetFailure) {
      throw const AccountProblem(
        'network-request-failed',
        'Periksa koneksi internetmu, lalu coba lagi.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    if (signOutPending != null) await signOutPending!.future;
    if (signOutFailure) {
      throw const AccountProblem(
        'network-request-failed',
        'Keluar gagal. Coba lagi.',
      );
    }
    savedUser = null;
  }
}

class MemoryNotificationPreferences implements NotificationPreferenceStore {
  final values = <String, NotificationPreferences>{};
  int reads = 0, writes = 0;
  bool loadFailure = false, saveFailure = false;
  Completer<void>? pending;
  @override
  Future<NotificationPreferences> load(String uid) async {
    reads++;
    if (loadFailure) throw StateError('unavailable');
    return values[uid] ?? const NotificationPreferences();
  }

  @override
  Future<void> save(String uid, NotificationPreferences value) async {
    writes++;
    if (pending != null) await pending!.future;
    if (saveFailure) throw StateError('disk unavailable');
    values[uid] = value;
  }
}

Future<void> openSettings(
  WidgetTester tester,
  SettingsAccounts accounts,
  MemoryNotificationPreferences prefs, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'Manrope'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: AccountSettingsPage(
        user: profileUser,
        profile: completeProfile,
        accounts: accounts,
        preferences: prefs,
        availability: MemoryAvailabilityStore(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

bool notificationValue(WidgetTester tester, String label) => tester
    .widget<Semantics>(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == label,
      ),
    )
    .properties
    .toggled!;
void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Preferences persist by account only after acknowledgement; failed writes keep the saved value',
    (tester) async {
      final prefs = MemoryNotificationPreferences();
      await openSettings(tester, SettingsAccounts(), prefs);
      expect(notificationValue(tester, 'Notifikasi undangan tim'), isTrue);
      prefs.pending = Completer<void>();
      final toggle = tester
          .widget<InkWell>(find.byKey(const ValueKey('settings-invitations')))
          .onTap!;
      toggle();
      toggle();
      await tester.pump();
      expect(prefs.writes, 1);
      expect(notificationValue(tester, 'Notifikasi undangan tim'), isTrue);
      await tester.ensureVisible(
        find.byKey(const ValueKey('settings-deadlines')),
      );
      await tester.tap(find.byKey(const ValueKey('settings-deadlines')));
      expect(prefs.writes, 1);
      prefs.pending!.complete();
      await tester.pumpAndSettle();
      expect(notificationValue(tester, 'Notifikasi undangan tim'), isFalse);
      expect(prefs.values[profileUser.uid]!.invitations, isFalse);
      expect(prefs.values.containsKey('another-user'), isFalse);
      prefs.pending = null;
      prefs.saveFailure = true;
      await tester.ensureVisible(
        find.byKey(const ValueKey('settings-deadlines')),
      );
      await tester.tap(find.byKey(const ValueKey('settings-deadlines')));
      await tester.pumpAndSettle();
      expect(notificationValue(tester, 'Notifikasi tenggat lomba'), isTrue);
      expect(
        find.text('Pilihan belum tersimpan. Coba ubah kembali.'),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'Failed preference load blocks overwriting; repeated retry loads once',
    (tester) async {
      final prefs = MemoryNotificationPreferences()..loadFailure = true;
      await openSettings(tester, SettingsAccounts(), prefs);
      await tester.tap(find.byKey(const ValueKey('settings-invitations')));
      await tester.pumpAndSettle();
      expect(prefs.writes, 0);
      prefs.loadFailure = false;
      final retry = tester
          .widget<TextButton>(
            find.widgetWithText(TextButton, 'Muat ulang pilihan'),
          )
          .onPressed!;
      retry();
      retry();
      await tester.pumpAndSettle();
      expect(prefs.reads, 2);
    },
  );
  testWidgets(
    'Logout cancellation and backdrop preserve the session; pending signout cannot be dismissed',
    (tester) async {
      final accounts = SettingsAccounts()..savedUser = profileUser;
      await openSettings(tester, accounts, MemoryNotificationPreferences());
      await tester.tap(find.text('Keluar akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(accounts.signOutCalls, 0);
      await tester.tap(find.text('Keluar akun'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 80));
      await tester.pumpAndSettle();
      expect(find.text('Keluar dari TemuTim?'), findsNothing);
      expect(accounts.signOutCalls, 0);
      accounts.signOutPending = Completer<void>();
      await tester.tap(find.text('Keluar akun'));
      await tester.pumpAndSettle();
      final yes = tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('settings-confirm-logout')),
          )
          .onPressed!;
      yes();
      yes();
      await tester.pump();
      expect(accounts.signOutCalls, 1);
      await tester.tapAt(const Offset(20, 80));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.drag(
        find.text('Keluar dari TemuTim?'),
        const Offset(0, 500),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Keluar…'), findsOneWidget);
      expect(find.byType(AccountEntryPage), findsNothing);
      accounts.signOutPending!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AccountEntryPage), findsOneWidget);
      expect(find.byType(AccountSettingsPage), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AccountSettingsPage), findsNothing);
    },
  );
  testWidgets('Signout errors preserve the account and can be retried', (
    tester,
  ) async {
    final accounts = SettingsAccounts()
      ..savedUser = profileUser
      ..signOutFailure = true;
    await openSettings(tester, accounts, MemoryNotificationPreferences());
    await tester.tap(find.text('Keluar akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar gagal. Coba lagi.'), findsOneWidget);
    expect(accounts.savedUser, same(profileUser));
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountSettingsPage), findsOneWidget);
  });
  testWidgets(
    'Password recovery validates, waits for acknowledgement and returns without signing out',
    (tester) async {
      final accounts = SettingsAccounts();
      await openSettings(tester, accounts, MemoryNotificationPreferences());
      await tester.tap(find.byKey(const ValueKey('settings-password')));
      await tester.pumpAndSettle();
      expect(find.byType(PasswordRecoveryPage), findsOneWidget);
      final field = find.byKey(const ValueKey('settings-recovery-email'));
      await tester.enterText(field, 'someone@example.com');
      await tester.tap(find.text('Kirim tautan reset'));
      await tester.pumpAndSettle();
      expect(accounts.resetCalls, 0);
      await tester.enterText(field, ' NADIA@UPI.EDU ');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      accounts.resetPending = Completer<void>();
      final send = tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Kirim tautan reset'),
          )
          .onPressed!;
      send();
      send();
      await tester.pump();
      expect(accounts.resetCalls, 1);
      expect(accounts.resetAddress, 'nadia@upi.edu');
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(PasswordRecoveryPage), findsOneWidget);
      accounts.resetPending!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Periksa emailmu'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Kembali ke pengaturan'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AccountSettingsPage), findsOneWidget);
      expect(accounts.signOutCalls, 0);
    },
  );
  testWidgets(
    'Settings opened from profile returns to the saved summary and retained editor',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final profiles = MemoryProfiles()..value = completeProfile;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: StudentAreaPage(
            preview: true,
            user: profileUser,
            repository: profiles,
            drafts: MemoryDrafts(),
            accounts: SettingsAccounts(),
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
      expect(find.text('Pengaturan akun'), findsOneWidget);
      await tester.tap(find.text('Kelola profil'));
      await tester.pumpAndSettle();
      expect(find.byType(MyProfilePage), findsOneWidget);
      expect(profiles.saves, 0);
    },
  );
  testWidgets('Small screen and large text keep account controls reachable', (
    tester,
  ) async {
    await openSettings(
      tester,
      SettingsAccounts(),
      MemoryNotificationPreferences(),
      size: const Size(320, 568),
      textScale: 1.8,
    );
    expect(tester.takeException(), isNull);
    await tester.drag(
      find.byKey(const ValueKey('settings-scroll')),
      const Offset(0, -1200),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Keluar akun'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Batal'));
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
  });
}
