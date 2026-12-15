import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/student_area.dart';
import 'package:temutim/screens/profile_page.dart';
import 'package:temutim/screens/my_profile_page.dart';
import 'package:temutim/models/student_profile.dart';

import 'profile_test.dart' show MemoryProfiles, MemoryDrafts, profileUser;
import 'student_home_test.dart' show completeProfile;

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets('Saved profile opens a summary before explicit editing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = MemoryProfiles()..value = completeProfile;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: StudentAreaPage(
          preview: true,
          user: profileUser,
          repository: repository,
          drafts: MemoryDrafts(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-Profil')));
    await tester.pumpAndSettle();
    expect(find.byType(MyProfilePage), findsOneWidget);
    expect(find.text('Edit profil'), findsOneWidget);
    expect(find.byType(ProfilePage), findsNothing);
    expect(find.text('Zikri Syadhan'), findsOneWidget);
    await tester.tap(find.text('Edit profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Edit profil'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali ke profil'));
    await tester.pumpAndSettle();
    expect(find.byType(MyProfilePage), findsOneWidget);
    expect(repository.saves, 0);
  });
  testWidgets(
    'Cancel keeps draft private; acknowledged save refreshes summary',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = MemoryProfiles()..value = completeProfile;
      final drafts = MemoryDrafts();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: StudentAreaPage(
            preview: true,
            user: profileUser,
            repository: repo,
            drafts: drafts,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Profil')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      final editor = tester.state(find.byType(ProfilePage));
      final field = find.byKey(const ValueKey('profile-experience'));
      await tester.ensureVisible(field);
      await tester.enterText(field, 'Pengalaman baru yang belum disimpan');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(MyProfilePage), findsOneWidget);
      expect(find.text('Pengalaman baru yang belum disimpan'), findsNothing);
      expect(repo.saves, 0);
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(ProfilePage)), same(editor));
      expect(
        tester.widget<TextField>(field).controller!.text,
        'Pengalaman baru yang belum disimpan',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      repo.pending = Completer<void>();
      drafts.pendingClear = Completer<void>();
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pump();
      expect(find.byType(MyProfilePage), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(ProfilePage), findsOneWidget);
      repo.pending!.complete();
      await tester.pump();
      expect(find.byType(MyProfilePage), findsNothing);
      drafts.pendingClear!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(MyProfilePage), findsOneWidget);
      expect(find.text('Pengalaman baru yang belum disimpan'), findsOneWidget);
      expect(repo.value!.experience, 'Pengalaman baru yang belum disimpan');
      expect(drafts.value, isNull);
    },
  );
  testWidgets('First profile completion still leads to Home', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = MemoryProfiles();
    final drafts = MemoryDrafts()
      ..value = const StudentProfile(
        fullName: 'Baru',
        nim: '2301847',
        programStudyId: 'bisnis-digital',
        skillIds: ['riset'],
        interestIds: ['business-case'],
      );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: StudentAreaPage(
          preview: true,
          user: profileUser,
          repository: repo,
          drafts: drafts,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lengkapi profil'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('profile-save')));
    await tester.pumpAndSettle();
    expect(find.text('Mulai dari lombanya.'), findsOneWidget);
    expect(find.byType(MyProfilePage), findsNothing);
  });
}
