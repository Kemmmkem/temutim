import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_profile.dart';
import 'package:temutim/screens/student_area.dart';
import 'package:temutim/screens/student_home.dart';
import 'package:temutim/screens/profile_page.dart';

import 'profile_test.dart' show MemoryProfiles, MemoryDrafts, profileUser;

const completeProfile = StudentProfile(
  fullName: 'Zikri Syadhan',
  nim: '2301847',
  programStudyId: 'bisnis-digital',
  skillIds: ['riset'],
  interestIds: ['business-case'],
);

class ThrowingClearDrafts extends MemoryDrafts {
  @override
  Future<void> clear(String uid) async {
    throw StateError('disk unavailable');
  }
}

Future<void> openHome(
  WidgetTester tester, {
  StudentProfile profile = completeProfile,
  HomeTeam? team,
  VoidCallback? onProfile,
  VoidCallback? onInvitations,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'Manrope'),
      home: StudentHomePage(
        profile: profile,
        onProfile: onProfile ?? () {},
        onInvitations: onInvitations,
        team: team,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('floating mail opens invitations from student home', (
    tester,
  ) async {
    var opens = 0;
    await openHome(tester, onInvitations: () => opens++);

    final mail = find.byKey(const ValueKey('student-floating-invitations'));
    expect(mail, findsOneWidget);
    await tester.tap(mail);
    await tester.pump();

    expect(opens, 1);
  });

  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Profile state survives a Home round trip with unsaved selections',
    (tester) async {
      final repo = MemoryProfiles()..value = completeProfile;
      await tester.pumpWidget(
        MaterialApp(
          home: StudentAreaPage(
            preview: true,
            user: profileUser,
            repository: repo,
            drafts: MemoryDrafts(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Profil')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      final editor = tester.state(find.byType(ProfilePage));
      await tester.tap(find.byKey(const ValueKey('nav-Beranda')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-avatar')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(ProfilePage)), same(editor));
    },
  );
  testWidgets(
    'A failed local cleanup does not navigate away after the cloud write',
    (tester) async {
      final repo = MemoryProfiles()..value = completeProfile;
      await tester.pumpWidget(
        MaterialApp(
          home: StudentAreaPage(
            preview: true,
            user: profileUser,
            repository: repo,
            drafts: ThrowingClearDrafts(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Profil')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pumpAndSettle();
      expect(repo.saves, 1);
      expect(find.byKey(const ValueKey('profile-save')), findsOneWidget);
      expect(
        find.text(
          'Profil tersimpan. Coba Simpan profil lagi untuk menyelesaikan draf.',
        ),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'Small screen and large text keep all home controls usable without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 700),
              textScaler: TextScaler.linear(1.6),
            ),
            child: StudentHomePage(
              profile: const StudentProfile(
                fullName: 'NamaYangSangatPanjang Sekali',
                nim: '2301847',
              ),
              onProfile: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('home-scroll')),
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('nav-Profil')), findsOneWidget);
    },
  );
  testWidgets(
    'Home uses saved name, no invented membership, filters and readable competition details',
    (tester) async {
      await openHome(tester);
      expect(find.text('Mulai dari lombanya.'), findsOneWidget);
      expect(find.text('Belum ada tim'), findsOneWidget);
      expect(find.text('Tim Nusantara'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('home-filter-Teknologi')));
      await tester.pumpAndSettle();
      expect(find.text('Innovation Hackathon'), findsOneWidget);
      expect(find.text('Business Case Challenge'), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey('home-detail-Tech')),
      );
      final homeScroll = tester
          .widget<SingleChildScrollView>(
            find.byKey(const ValueKey('home-scroll')),
          )
          .controller!;
      final offsetBeforeDetail = homeScroll.offset;
      await tester.tap(find.byKey(const ValueKey('home-detail-Tech')));
      await tester.pumpAndSettle();
      expect(find.text('30 Nov 2026'), findsWidgets);
      expect(find.text('Detail lomba'), findsOneWidget);
      expect(find.text('Cari tim'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(homeScroll.offset, offsetBeforeDetail);
      expect(find.text('Business Case Challenge'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('home-invitations')));
      await tester.pumpAndSettle();
      expect(find.text('Undangan'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali dari undangan'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Fixed navigation and avatar return to editable profile', (
    tester,
  ) async {
    var opens = 0;
    await openHome(tester, onProfile: () => opens++);
    final nav = find.byKey(const ValueKey('student-navigation'));
    final before = tester.getTopLeft(nav);
    await tester.tap(find.byKey(const ValueKey('home-hero')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Cari nama lomba'), findsOneWidget);
    expect(find.text('Mulai dari lombanya.'), findsOneWidget);
    expect(tester.getTopLeft(nav), before);
    await tester.tap(find.byKey(const ValueKey('nav-Profil')));
    await tester.pumpAndSettle();
    expect(opens, 1);
    await tester.tap(find.byKey(const ValueKey('home-avatar')));
    await tester.pump();
    expect(opens, 2);
  });
  testWidgets(
    'Existing complete profile opens Home; edit/save waits for acknowledgement and draft cleanup',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = MemoryProfiles()..value = completeProfile;
      final drafts = MemoryDrafts()..pendingClear = Completer<void>();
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
      expect(find.text('Mulai dari lombanya.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('nav-Profil')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      repo.fail = true;
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('profile-save')), findsOneWidget);
      expect(find.text('Mulai dari lombanya.'), findsNothing);
      repo.fail = false;
      repo.pending = Completer<void>();
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pump();
      expect(find.text('Mulai dari lombanya.'), findsNothing);
      repo.pending!.complete();
      await tester.pump();
      expect(find.text('Mulai dari lombanya.'), findsNothing);
      drafts.pendingClear!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Profil'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('nav-Beranda')));
      await tester.pumpAndSettle();
      expect(find.text('Mulai dari lombanya.'), findsOneWidget);
      expect(repo.saves, 2);
    },
  );
}
