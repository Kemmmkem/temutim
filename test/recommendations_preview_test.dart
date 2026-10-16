import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/screens/candidate_recommendations_page.dart';

void main() {
  testWidgets('Recommendations preview matches saved design source', (
    tester,
  ) async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final need = TeamNeed(
      competitionId: 'Business',
      name: 'Tim Uji',
      role: 'Riset & analisis',
      additionalMembers: 2,
      skills: ['Analisis bisnis', 'Pitching'],
      revision: 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: RepaintBoundary(
          key: const ValueKey('recommendation-preview'),
          child: CandidateRecommendationsPage(need: need),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final asset in [
        'detail-back',
        'detail-close',
        'profile-trophy',
        'recommendation-book',
      ]) {
        await precacheImage(
          AssetImage('assets/temutim/$asset.png'),
          tester.element(find.byKey(const ValueKey('recommendation-preview'))),
        );
      }
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('recommendation-preview')),
      matchesGoldenFile('previews/recommendations.png'),
    );
  });
}
