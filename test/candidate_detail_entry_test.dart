import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/screens/candidate_recommendations_page.dart';

void main() {
  testWidgets(
    'Lihat profil opens a full Detail kandidat page instead of a summary sheet',
    (tester) async {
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
          home: CandidateRecommendationsPage(need: need),
        ),
      );
      await tester.pumpAndSettle();
      final profile = find.byKey(
        const ValueKey('candidate-profile-Business-Ardi'),
      );
      await tester.ensureVisible(profile);
      await tester.tap(profile);
      await tester.pumpAndSettle();
      expect(find.text('Detail kandidat'), findsOneWidget);
      expect(find.text('Tentang kandidat'), findsOneWidget);
      expect(find.text('Undang ke Tim'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byKey(const ValueKey('nav-Lomba')), findsOneWidget);
    },
  );
}
