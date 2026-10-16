import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/competition_explore_page.dart';

void main() {
  testWidgets('Dedicated explorer default screenshot', (tester) async {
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
        home: const RepaintBoundary(
          key: ValueKey('explore-preview'),
          child: CompetitionExplorePage(),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final name in [
        'robot',
        'profile-trophy',
        'profile-users',
        'profile-house',
        'profile-userround',
        'profile-arrowright',
        'detail-back',
        'detail-calendar',
        'explore-search',
      ]) {
        await precacheImage(
          AssetImage('assets/temutim/$name.png'),
          tester.element(find.byKey(const ValueKey('explore-preview'))),
        );
      }
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('explore-preview')),
      matchesGoldenFile('previews/competition-explore.png'),
    );
  });
}
