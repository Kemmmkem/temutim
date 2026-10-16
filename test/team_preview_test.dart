import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/competition_preview.dart';
import 'package:temutim/screens/create_team_page.dart';

void main() {
  testWidgets('Team form matches the saved Figma reference', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: RepaintBoundary(
          key: const ValueKey('team-preview'),
          child: CreateTeamPage(competition: competitionPreviews.first),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final name in [
        'robot',
        'profile-trophy',
        'profile-chevron',
        'detail-back',
        'detail-check',
        'team-plus',
        'team-minus',
      ]) {
        await precacheImage(
          AssetImage('assets/temutim/$name.png'),
          tester.element(find.byKey(const ValueKey('team-preview'))),
        );
      }
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('team-preview')),
      matchesGoldenFile('previews/team-form.png'),
    );
  });
}
