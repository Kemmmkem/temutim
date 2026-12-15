import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/student_area.dart';
import 'package:temutim/screens/account_settings_page.dart';
import 'package:temutim/widgets/student_navigation.dart';
import 'package:temutim/widgets/lecturer_ui.dart';
import 'package:temutim/screens/lecturer_profile_page.dart';
import 'package:temutim/services/account_service.dart';

import 'account_settings_test.dart'
    show SettingsAccounts, MemoryNotificationPreferences;
import 'profile_test.dart' show MemoryProfiles, MemoryDrafts, profileUser;
import 'student_home_test.dart' show completeProfile;
import 'support/memory_availability_store.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Student settings keeps Profile selected and returns to Home through navbar',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          home: StudentAreaPage(preview: true,
            user: profileUser,
            repository: MemoryProfiles()..value = completeProfile,
            drafts: MemoryDrafts(),
            accounts: SettingsAccounts(),
            notificationPreferences: MemoryNotificationPreferences(),
            availability: MemoryAvailabilityStore(),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('nav-Profil')));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Pengaturan akun'));
      await t.pumpAndSettle();
      expect(find.byType(AccountSettingsPage), findsOneWidget);
      expect(
        t.widget<StudentNavigation>(find.byType(StudentNavigation)).selected,
        'Profil',
      );
      await t.tap(find.byKey(const ValueKey('nav-Beranda')));
      await t.pumpAndSettle();
      expect(find.byType(AccountSettingsPage), findsNothing);
      expect(
        t.widget<StudentNavigation>(find.byType(StudentNavigation)).selected,
        'Beranda',
      );
    },
  );

  testWidgets(
    'Lecturer profile navbar keeps Profile selected and returns destination',
    (t) async {
      String? result;
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LecturerProfilePage(
                        user: AccountUser(
                          uid: 'lecturer',
                          email: 'lecturer@upi.edu',
                          name: 'Dosen',
                          emailVerified: true,
                          isLecturer: true,
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Buka'));
      await t.pumpAndSettle();
      expect(
        t.widget<LecturerNavigation>(find.byType(LecturerNavigation)).selected,
        'Profil',
      );
      await t.tap(find.text('Kegiatan aktif'));
      await t.pumpAndSettle();
      expect(result, 'Kegiatan');
      expect(find.byType(LecturerProfilePage), findsNothing);
    },
  );
}
