import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/candidate_preview.dart';
import 'package:temutim/models/preview_invitations.dart';
import 'package:temutim/screens/create_team_page.dart';
import 'package:temutim/screens/invitations_page.dart';
import 'package:temutim/screens/my_teams_page.dart';
import 'package:temutim/screens/student_home.dart';
import 'package:temutim/services/team_repository.dart';

import 'candidate_detail_test.dart' show detailNeed;
import 'invitations_test.dart' show showInvitations, clickDecision;
import 'student_home_test.dart' show completeProfile;
import 'team_need_test.dart' show MemoryTeams;

Future<void> showTeam(
  WidgetTester tester,
  TeamWorkspace teams, {
  String id = 'Business',
  bool small = false,
}) async {
  tester.view.physicalSize = small
      ? const Size(320, 650)
      : const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'Manrope'),
      home: MediaQuery(
        data: MediaQueryData(
          size: small ? const Size(320, 650) : const Size(390, 844),
          textScaler: TextScaler.linear(small ? 1.8 : 1),
        ),
        child: MyTeamsPage(
          teams: teams,
          ownerName: 'Zikri Syadhan',
          initialCompetitionId: id,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Figma team action and navigation stay fixed and member overlay preserves scroll',
    (tester) async {
      final repository = MemoryTeams()..items = [detailNeed('Business')];
      final teams = TeamWorkspace(uid: 'owner', repository: repository);
      addTearDown(teams.dispose);
      await showTeam(tester, teams);
      expect(teams.invitationPreview.studentName, 'Zikri Syadhan');
      final footer = find.byKey(const ValueKey('recommend-team-Business'));
      final nav = find.byKey(const ValueKey('student-navigation'));
      final footerBefore = tester.getTopLeft(footer),
          navBefore = tester.getTopLeft(nav);
      final member = find.byKey(const ValueKey('team-member-self'));
      await tester.ensureVisible(member);
      await tester.pumpAndSettle();
      final scroll = tester
          .widget<SingleChildScrollView>(
            find.byKey(const ValueKey('my-team-scroll')),
          )
          .controller!;
      final offset = scroll.offset;
      await tester.tap(member);
      await tester.pumpAndSettle();
      expect(find.text('Kontribusi di tim'), findsOneWidget);
      expect(find.text('Zikri Syadhan'), findsOneWidget);
      expect(find.text('Riset & analisis'), findsWidgets);
      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(scroll.offset, offset);
      await tester.drag(
        find.byKey(const ValueKey('my-team-scroll')),
        const Offset(0, -1800),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(footer), footerBefore);
      expect(tester.getTopLeft(nav), navBefore);
      expect(repository.saves, 0);
      expect(find.byKey(const ValueKey('edit-team-Business')), findsOneWidget);
    },
  );

  testWidgets(
    'Multiple teams scope pending examples and readiness to selected competition',
    (tester) async {
      final repository = MemoryTeams()
        ..items = [
          detailNeed('Business'),
          detailNeed('Tech'),
          detailNeed('Research'),
        ];
      final teams = TeamWorkspace(uid: 'owner', repository: repository);
      addTearDown(teams.dispose);
      for (final id in ['Business', 'Tech', 'Research']) {
        teams.invitationPreview.send(
          candidateExamples[id]!.first,
          detailNeed(id),
        );
      }
      await showTeam(tester, teams, id: 'Research');
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('Undangan menunggu · 1'), findsOneWidget);
      expect(find.text('Nisa Aulia'), findsOneWidget);
      expect(find.text('Ardi Pratama'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('team-choice-Tech')));
      await tester.pumpAndSettle();
      expect(find.text('1/3'), findsOneWidget);
      expect(find.text(candidateExamples['Tech']!.first.name), findsOneWidget);
      expect(find.text('Nisa Aulia'), findsNothing);
      expect(
        find.text('Syarat lomba: 3–4 anggota, termasuk kamu.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byKey(const ValueKey('team-readiness')),
            )
            .value,
        closeTo(1 / 3, .001),
      );
      expect(repository.saves, 0);
    },
  );

  testWidgets(
    'Only accepted incoming example opens joined team and reset restores actual creator state',
    (tester) async {
      final repository = MemoryTeams()..items = [detailNeed('Business')];
      final teams = TeamWorkspace(uid: 'owner', repository: repository);
      addTearDown(teams.dispose);
      final session = teams.invitationPreview..studentName = 'Zikri Syadhan';
      session.send(
        candidateExamples['Business']!.first,
        repository.items.single,
      );
      await showInvitations(tester, session, teams: teams);
      expect(find.byKey(const ValueKey('joined-team-preview')), findsNothing);
      await clickDecision(tester, 'invitation-accept');
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('joined-team-preview')), findsNothing);
      await clickDecision(tester, 'invitation-accept');
      await tester.tap(
        find.byKey(const ValueKey('invitation-decision-confirm')),
      );
      await tester.pumpAndSettle();
      final joined = find.byKey(const ValueKey('joined-team-preview'));
      await tester.ensureVisible(joined);
      await tester.tap(joined);
      await tester.pumpAndSettle();
      expect(find.byType(MyTeamsPage), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
      expect(find.text('Maya Putri'), findsOneWidget);
      expect(find.text('Zikri Syadhan · Kamu'), findsOneWidget);
      expect(find.text('Undangan menunggu · 0'), findsOneWidget);
      expect(find.text('Ardi Pratama'), findsNothing);
      expect(find.text('Cari anggota'), findsNothing);
      expect(find.text('Ubah kebutuhan tim'), findsNothing);
      session.decide(PreviewDecision.pending);
      await tester.pumpAndSettle();
      expect(find.text('1/3'), findsOneWidget);
      expect(find.text('Maya Putri'), findsNothing);
      expect(find.text('1 anggota · Kamu pembuat tim'), findsOneWidget);
      expect(repository.saves, 0);
      expect(teams.items.single, same(repository.items.single));
    },
  );

  testWidgets(
    'Sent invitation team link opens the right saved team and keeps editing authenticated',
    (tester) async {
      final repository = MemoryTeams()
        ..items = [detailNeed('Business'), detailNeed('Tech')];
      final teams = TeamWorkspace(uid: 'owner', repository: repository);
      addTearDown(teams.dispose);
      final session = teams.invitationPreview..studentName = 'Zikri Syadhan';
      session.send(candidateExamples['Tech']!.first, repository.items.last);
      await showInvitations(tester, session, sent: true, teams: teams);
      final link = find.byKey(const ValueKey('sent-team-Tech-Raka'));
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.text('Innovation Hackathon'), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const ValueKey('team-choice-Tech')))
            .selected,
        isTrue,
      );
      final edit = find.byKey(const ValueKey('edit-team-Tech'));
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(find.byType(CreateTeamPage), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('team-name')),
        'Tim Tech Diperbarui',
      );
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pumpAndSettle();
      expect(repository.saves, 1);
      expect(
        find.text('Masuk terlebih dahulu untuk menyimpan kebutuhan tim.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Joined team navigation returns through invitation to real profile callback',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final teams = TeamWorkspace(uid: 'owner', repository: MemoryTeams());
      addTearDown(teams.dispose);
      var opens = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: StudentHomePage(
            profile: completeProfile,
            teams: teams,
            onProfile: () => opens++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-invitations')));
      await tester.pumpAndSettle();
      await clickDecision(tester, 'invitation-accept');
      await tester.tap(
        find.byKey(const ValueKey('invitation-decision-confirm')),
      );
      await tester.pumpAndSettle();
      final team = find.byKey(const ValueKey('joined-team-preview'));
      await tester.ensureVisible(team);
      await tester.tap(team);
      await tester.pumpAndSettle();
      expect(find.text('Zikri Syadhan · Kamu'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('nav-Profil')));
      await tester.pumpAndSettle();
      expect(opens, 1);
      expect(find.byType(MyTeamsPage), findsNothing);
      expect(find.byType(InvitationsPage), findsNothing);
    },
  );

  testWidgets(
    'Small display and large text keep team and member summary scrollable',
    (tester) async {
      final repository = MemoryTeams()..items = [detailNeed('Business')];
      final teams = TeamWorkspace(uid: 'owner', repository: repository);
      addTearDown(teams.dispose);
      await showTeam(tester, teams, small: true);
      final member = find.byKey(const ValueKey('team-member-self'));
      await tester.ensureVisible(member);
      await tester.tap(member);
      await tester.pumpAndSettle();
      final close = find.text('Tutup');
      await tester.ensureVisible(close);
      await tester.tap(close);
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('my-team-scroll')),
        const Offset(0, -2200),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('recommend-team-Business')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      expect(repository.saves, 0);
    },
  );
}
