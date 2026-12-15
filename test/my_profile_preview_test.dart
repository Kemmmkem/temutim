import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_profile.dart';
import 'package:temutim/screens/my_profile_page.dart';
import 'package:temutim/widgets/student_navigation.dart';

import 'profile_test.dart' show profileUser;

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  const profile = StudentProfile(
    fullName: 'Nadia Putri',
    nim: '2301847',
    programStudyId: 'bisnis-digital',
    skillIds: ['riset', 'penulisan', 'analisis-data'],
    interestIds: ['business-case', 'karya-ilmiah'],
    experience: 'Finalis business case kampus.\nKontribusi: riset pasar dan merangkum insight untuk presentasi tim.',
    certificate: {
      'name': 'Sertifikat Finalis.pdf',
      'contentType': 'application/pdf',
      'size': 524288,
    },
    portfolio: {
      'name': 'Portofolio Riset.pdf',
      'contentType': 'application/pdf',
      'size': 1245184,
    },
  );
  testWidgets('Profile summary visual reference at top and bottom', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('summary-preview'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Manrope'),
          home: MyProfilePage(
            profile: profile,
            user: profileUser,
            onEdit: () {},
            onNavigate: (_) {},
            onInvitations: () {},
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final asset in [
        'detail-back',
        'home-mail',
        'candidate-file',
        'candidate-open',
        'profile-house',
        'profile-trophy',
        'profile-users',
        'profile-userround',
      ]) {
        await precacheImage(
          AssetImage('assets/temutim/$asset.png'),
          tester.element(find.byType(MyProfilePage)),
        );
      }
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('summary-preview')),
      matchesGoldenFile('previews/my-profile-top.png'),
    );
    await tester.drag(
      find.byKey(const ValueKey('my-profile-scroll')),
      const Offset(0, -1600),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('summary-preview')),
      matchesGoldenFile('previews/my-profile-bottom.png'),
    );
    expect(find.text('nadia@upi.edu'), findsOneWidget);
    expect(find.text('Sertifikat Finalis.pdf'), findsOneWidget);
  });
  testWidgets(
    'Long identity and large text remain usable; missing fields stay honest',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var edits = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.8)),
            child: child!,
          ),
          home: MyProfilePage(
            profile: const StudentProfile(
              fullName: 'Nadia Putri Dengan Nama Sangat Panjang',
              nim: '2301847',
              programStudyId: 'desain-produk-industri',
              skillIds: [
                'riset',
                'desain',
                'pitching',
                'penulisan',
                'pemrograman',
                'analisis-data',
              ],
              interestIds: [
                'business-case',
                'karya-ilmiah',
                'hackathon',
                'desain-ui-ux',
              ],
            ),
            user: profileUser,
            onEdit: () => edits++,
            onNavigate: (_) {},
            onInvitations: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byKey(const ValueKey('my-profile-scroll')),
        const Offset(0, -2500),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Belum ada portofolio'), findsOneWidget);
      expect(find.text('Belum ada sertifikat'), findsOneWidget);
      await tester.tap(find.text('Edit profil'));
      await tester.pumpAndSettle();
      expect(edits, 1);
    },
  );

  testWidgets('Profile uses compact navigation and scrolls its edit action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MyProfilePage(
          profile: profile,
          user: profileUser,
          onEdit: () {},
          onNavigate: (_) {},
          onInvitations: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-invitations')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('student-floating-invitations')),
      findsNothing,
    );
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey('edit-profile')),
        matching: find.byKey(const ValueKey('my-profile-scroll')),
      ),
      findsOneWidget,
    );
    expect(tester.getSize(find.byType(StudentNavigation)).height, 76);
  });
}
