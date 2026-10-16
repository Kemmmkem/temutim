import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_profile.dart';
import 'package:temutim/screens/student_home.dart';

void main() {
  testWidgets(
    'Corrected home reference, including sample team state, top and scrolled',
    (tester) async {
      await (FontLoader(
        'Manrope',
      )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: RepaintBoundary(
            key: const ValueKey('home-preview'),
            child: StudentHomePage(
              profile: const StudentProfile(
                fullName: 'Nadia Putri',
                nim: '2301847',
              ),
              team: const HomeTeam(
                name: 'Tim Nusantara',
                memberCount: 1,
                status: 'Masih mencari anggota.',
              ),
              onProfile: () {},
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        for (final asset in [
          'home-mail',
          'brand-mark',
          'robot',
          'profile-house',
          'profile-trophy',
          'profile-users',
          'profile-userround',
          'profile-arrowright',
        ]) {
          await precacheImage(
            AssetImage('assets/temutim/$asset.png'),
            tester.element(find.byKey(const ValueKey('home-preview'))),
          );
        }
      });
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('home-preview')),
        matchesGoldenFile('previews/student-home-top.png'),
      );
      await tester.drag(
        find.byKey(const ValueKey('home-scroll')),
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('home-preview')),
        matchesGoldenFile('previews/student-home-scrolled.png'),
      );
    },
  );
}
