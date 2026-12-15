import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/screens/my_teams_page.dart';
import 'package:temutim/services/team_repository.dart';

import 'team_need_test.dart' show MemoryTeams;

void main() {
  testWidgets(
    'Saved team opens a labelled candidate preview without another save',
    (tester) async {
      await (FontLoader(
        'Manrope',
      )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = MemoryTeams()
        ..items = [
          TeamNeed(
            competitionId: 'Business',
            name: 'Tim Uji',
            role: 'Riset & analisis',
            additionalMembers: 2,
            skills: ['Analisis bisnis', 'Pitching'],
            revision: 1,
          ),
        ];
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
      addTearDown(teams.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: MyTeamsPage(teams: teams, ownerName: 'Alice'),
        ),
      );
      await tester.pumpAndSettle();
      final entry = find.text('Cari anggota');
      expect(entry, findsOneWidget);
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.text('Temukan rekan tim.'), findsOneWidget);
      expect(
        find.text(
          'Data kandidat contoh · diurutkan menurut kecocokan skill, bukan hasil AI.',
        ),
        findsOneWidget,
      );
      expect(repo.saves, 0);
    },
  );
}
