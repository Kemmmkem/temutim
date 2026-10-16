import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/competition_preview.dart';
import 'package:temutim/screens/competition_detail_page.dart';

void main() {
  testWidgets('Business detail reference at top and bottom', (tester) async {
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
          key: const ValueKey('detail-preview'),
          child: CompetitionDetailPage(competition: competitionPreviews.first),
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
        'detail-back',
        'detail-check',
        'detail-calendar',
      ]) {
        await precacheImage(
          AssetImage('assets/temutim/$name.png'),
          tester.element(find.byKey(const ValueKey('detail-preview'))),
        );
      }
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('detail-preview')),
      matchesGoldenFile('previews/competition-detail-top.png'),
    );
    await tester.drag(
      find.byKey(const ValueKey('detail-scroll')),
      const Offset(0, -1200),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('detail-preview')),
      matchesGoldenFile('previews/competition-detail-bottom.png'),
    );
  });
}
