import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/profile_page.dart';

import 'profile_test.dart' show MemoryProfiles, MemoryDrafts, profileUser;

void main() {
  testWidgets('Profile reference previews at top and after scrolling', (
    tester,
  ) async {
    final font = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/temutim/manrope.ttf'));
    await font.load();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: RepaintBoundary(
          key: const ValueKey('preview'),
          child: ProfilePage(
            user: profileUser,
            initialNim: '2301847',
            repository: MemoryProfiles(),
            drafts: MemoryDrafts(),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final asset in [
        'brand-mark',
        'robot',
        'profile-house',
        'profile-trophy',
        'profile-users',
        'profile-userround',
        'profile-chevron',
        'profile-upload',
      ]) {
        await precacheImage(
          AssetImage('assets/temutim/$asset.png'),
          tester.element(find.byKey(const ValueKey('preview'))),
        );
      }
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('preview')),
      matchesGoldenFile('previews/profile-top.png'),
    );
    await tester.drag(
      find.byKey(const ValueKey('profile-scroll')),
      const Offset(0, -800),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('preview')),
      matchesGoldenFile('previews/profile-bottom.png'),
    );
  });
}
