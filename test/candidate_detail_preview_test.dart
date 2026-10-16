import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/candidate_preview.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/screens/candidate_detail_page.dart';

void main() {
  testWidgets('Candidate detail top and bottom visual previews', (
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
          key: const ValueKey('candidate-detail-preview'),
          child: CandidateDetailPage(
            candidate: candidateExamples['Business']!.first,
            need: need,
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final name in [
        'detail-back',
        'candidate-file',
        'candidate-open',
        'profile-house',
        'profile-trophy',
        'profile-users',
        'profile-userround',
      ]) {
        await precacheImage(
          AssetImage('assets/temutim/$name.png'),
          tester.element(
            find.byKey(const ValueKey('candidate-detail-preview')),
          ),
        );
      }
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('candidate-detail-preview')),
      matchesGoldenFile('previews/candidate-detail-top.png'),
    );
    await tester.drag(
      find.byKey(const ValueKey('candidate-detail-scroll')),
      const Offset(0, -1800),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('candidate-detail-preview')),
      matchesGoldenFile('previews/candidate-detail-bottom.png'),
    );
  });
}
