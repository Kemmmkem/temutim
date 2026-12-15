import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/candidate_preview.dart';
import 'package:temutim/models/preview_invitations.dart';
import 'package:temutim/screens/candidate_detail_page.dart';
import 'package:temutim/screens/invitations_page.dart';
import 'package:temutim/screens/my_teams_page.dart';
import 'package:temutim/screens/student_home.dart';
import 'package:temutim/services/team_repository.dart';

import 'candidate_detail_test.dart' show detailNeed;
import 'student_home_test.dart' show completeProfile;
import 'team_need_test.dart' show MemoryTeams;

Future<void> showInvitations(
  WidgetTester tester,
  InvitationPreviewSession session, {
  bool sent = false,
  bool small = false,
  TeamWorkspace? teams,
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
        child: InvitationsPage(
          session: session,
          teams: teams,
          initialSent: sent,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> clickDecision(WidgetTester tester, String key) async {
  final target = find.byKey(ValueKey(key));
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });

  test(
    'Preview sessions deduplicate sends and isolate accounts and decisions',
    () {
      final first = InvitationPreviewSession(),
          other = InvitationPreviewSession();
      addTearDown(first.dispose);
      addTearDown(other.dispose);
      final candidate = candidateExamples['Business']!.first;
      expect(first.send(candidate, detailNeed('Business')), isTrue);
      expect(first.send(candidate, detailNeed('Business')), isFalse);
      expect(first.sent.length, 1);
      expect(other.sent, isEmpty);
      expect(() => first.sent.clear(), throwsUnsupportedError);
      first.decide(PreviewDecision.accepted);
      expect(first.decision(), PreviewDecision.accepted);
      expect(first.decision(faculty: true), PreviewDecision.pending);
      expect(other.decision(), PreviewDecision.pending);
    },
  );

  testWidgets(
    'Cancel and explicit accept/reject/reset keep Firebase-backed team untouched',
    (tester) async {
      final repository = MemoryTeams()..items = [detailNeed('Business')];
      final teams = TeamWorkspace(uid: 'private-owner', repository: repository);
      addTearDown(teams.dispose);
      await teams.load();
      final session = teams.invitationPreview;
      await showInvitations(tester, session, teams: teams);
      await clickDecision(tester, 'invitation-accept');
      expect(find.text('Terima undangan?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(session.decision(), PreviewDecision.pending);
      await clickDecision(tester, 'invitation-accept');
      final confirm = tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('invitation-decision-confirm')),
          )
          .onPressed!;
      confirm();
      confirm();
      await tester.pumpAndSettle();
      expect(session.decision(), PreviewDecision.accepted);
      expect(find.text('Diterima · contoh'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Undangan'), findsOneWidget);
      final reset = find.text('Ulangi contoh');
      await tester.ensureVisible(reset);
      await tester.tap(reset);
      await tester.pumpAndSettle();
      await clickDecision(tester, 'invitation-reject');
      expect(find.text('Tolak undangan?'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('invitation-decision-confirm')),
      );
      await tester.pumpAndSettle();
      expect(session.decision(), PreviewDecision.rejected);
      expect(session.sent, isEmpty);
      expect(repository.saves, 0);
      expect(teams.items.length, 1);
      expect(teams.items.single, same(repository.items.single));
    },
  );

  testWidgets('Faculty decision stays independent when switching tabs', (
    tester,
  ) async {
    final session = InvitationPreviewSession();
    addTearDown(session.dispose);
    await showInvitations(tester, session);
    await tester.tap(find.byKey(const ValueKey('invitation-tab-Dosen')));
    await tester.pumpAndSettle();
    expect(find.text('Dr. Raka Pratama'), findsOneWidget);
    await clickDecision(tester, 'invitation-accept');
    await tester.tap(find.byKey(const ValueKey('invitation-decision-confirm')));
    await tester.pumpAndSettle();
    expect(session.decision(faculty: true), PreviewDecision.accepted);
    await tester.tap(find.byKey(const ValueKey('invitation-tab-Masuk')));
    await tester.pumpAndSettle();
    expect(session.decision(), PreviewDecision.pending);
    expect(find.byKey(const ValueKey('invitation-accept')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('invitation-tab-Dosen')));
    await tester.pumpAndSettle();
    expect(find.text('Diterima · contoh'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Outgoing is empty until confirmed, uses actual team and opens pending candidate',
    (tester) async {
      final session = InvitationPreviewSession();
      addTearDown(session.dispose);
      await showInvitations(tester, session, sent: true);
      expect(find.text('Belum ada undangan contoh.'), findsOneWidget);
      final candidate = candidateExamples['Tech']!.first;
      session.send(candidate, detailNeed('Tech'));
      await tester.pumpAndSettle();
      expect(find.text(candidate.name), findsOneWidget);
      expect(find.text('Tim Asli'), findsOneWidget);
      expect(find.text('Innovation Hackathon'), findsOneWidget);
      final link = find.byKey(ValueKey('sent-candidate-${candidate.id}'));
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.byType(CandidateDetailPage), findsOneWidget);
      expect(find.text('Lihat undangan'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali ke rekomendasi'));
      await tester.pumpAndSettle();
      expect(find.text('Menunggu jawaban.'), findsOneWidget);
      expect(session.sent.length, 1);
    },
  );

  testWidgets(
    'Small display and enlarged text keep decisions and fixed navigation usable',
    (tester) async {
      final session = InvitationPreviewSession();
      addTearDown(session.dispose);
      await showInvitations(tester, session, small: true);
      final nav = tester.getTopLeft(
        find.byKey(const ValueKey('student-navigation')),
      );
      await clickDecision(tester, 'invitation-reject');
      final cancel = find.text('Batal');
      await tester.ensureVisible(cancel);
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(session.decision(), PreviewDecision.pending);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('student-navigation'))),
        nav,
      );
      await tester.tap(find.byKey(const ValueKey('invitation-tab-Dosen')));
      await tester.pumpAndSettle();
      await clickDecision(tester, 'invitation-accept');
      await tester.tap(find.byTooltip('Tutup konfirmasi keputusan'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Candidate send is visible from Home across navigation with zero team writes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = MemoryTeams()..items = [detailNeed('Business')];
      final teams = TeamWorkspace(uid: 'owner', repository: repository);
      addTearDown(teams.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: StudentHomePage(
            profile: completeProfile,
            onProfile: () {},
            teams: teams,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Tim')));
      await tester.pumpAndSettle();
      final search = find.text('Cari anggota');
      expect(find.byType(MyTeamsPage), findsOneWidget);
      expect(
        search,
        findsOneWidget,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((widget) => widget.data)
            .whereType<String>()
            .join(' | '),
      );
      await tester.ensureVisible(search);
      await tester.tap(search);
      await tester.pumpAndSettle();
      final candidateLink = find.byKey(
        const ValueKey('candidate-profile-Business-Ardi'),
      );
      await tester.ensureVisible(candidateLink);
      await tester.tap(candidateLink);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('candidate-invite')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('candidate-invite-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kembali ke profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat undangan'));
      await tester.pumpAndSettle();
      expect(find.byType(InvitationsPage), findsOneWidget);
      expect(find.text('Tim Asli'), findsOneWidget);
      expect(find.text('Ardi Pratama'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('nav-Beranda')));
      await tester.pumpAndSettle();
      expect(find.byType(InvitationsPage), findsNothing);
      expect(find.text('TemuTim'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('home-invitations')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('invitation-tab-Terkirim')));
      await tester.pumpAndSettle();
      expect(find.text('Ardi Pratama'), findsOneWidget);
      expect(teams.invitationPreview.sent.length, 1);
      expect(repository.saves, 0);
      expect(teams.items.single, same(repository.items.single));
    },
  );
}
