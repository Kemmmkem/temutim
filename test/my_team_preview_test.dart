import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/candidate_preview.dart';
import 'package:temutim/models/preview_invitations.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/screens/my_teams_page.dart';
import 'package:temutim/services/team_repository.dart';

import 'team_need_test.dart' show MemoryTeams;

void main() {
  testWidgets(
    'My team creator, pending, member and accepted example visual previews',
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
        name: 'Tim Nusantara',
        role: 'Riset & analisis',
        additionalMembers: 2,
        skills: ['Analisis bisnis', 'Pitching'],
      );
      final teams = TeamWorkspace(
        uid: 'owner',
        repository: MemoryTeams()..items = [need],
      );
      addTearDown(teams.dispose);
      await teams.load();
      teams.invitationPreview.send(candidateExamples['Business']!.first, need);
      Widget page({bool joined = false}) => RepaintBoundary(
        key: const ValueKey('my-team-preview'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Manrope'),
          home: MyTeamsPage(
            key: ValueKey(joined),
            teams: teams,
            ownerName: 'Nadia Contoh',
            showJoinedPreview: joined,
          ),
        ),
      );
      await tester.pumpWidget(page());
      await tester.runAsync(() async {
        for (final asset in [
          'detail-back',
          'detail-close',
          'home-mail',
          'team-chevron',
          'team-pencil',
          'profile-house',
          'profile-trophy',
          'profile-users',
          'profile-userround',
        ]) {
          await precacheImage(
            AssetImage('assets/temutim/$asset.png'),
            tester.element(find.byKey(const ValueKey('my-team-preview'))),
          );
        }
      });
      await tester.pumpAndSettle();
      final boundary = find.byKey(const ValueKey('my-team-preview'));
      await expectLater(
        boundary,
        matchesGoldenFile('previews/my-team-top.png'),
      );
      await tester.drag(
        find.byKey(const ValueKey('my-team-scroll')),
        const Offset(0, -1600),
      );
      await tester.pumpAndSettle();
      await expectLater(
        boundary,
        matchesGoldenFile('previews/my-team-bottom.png'),
      );
      final member = find.byKey(const ValueKey('team-member-self'));
      await tester.ensureVisible(member);
      await tester.tap(member);
      await tester.pumpAndSettle();
      await expectLater(
        boundary,
        matchesGoldenFile('previews/my-team-member.png'),
      );
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      teams.invitationPreview.decide(PreviewDecision.accepted);
      await tester.pumpWidget(page(joined: true));
      await tester.pumpAndSettle();
      await expectLater(
        boundary,
        matchesGoldenFile('previews/my-team-joined.png'),
      );
    },
  );
}
