import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/candidate_preview.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/screens/candidate_detail_page.dart';
import 'package:temutim/screens/candidate_recommendations_page.dart';
import 'package:temutim/screens/create_team_page.dart';
import 'package:temutim/screens/my_teams_page.dart';
import 'package:temutim/screens/student_home.dart';
import 'package:temutim/services/team_repository.dart';

import 'team_need_test.dart' show MemoryTeams;
import 'student_home_test.dart' show completeProfile;

TeamNeed detailNeed(String id) => TeamNeed(
  competitionId: id,
  name: 'Tim Asli',
  role: teamOptions[id]!.roles.first,
  additionalMembers: teamOptions[id]!.min - 1,
  skills: teamOptions[id]!.skills.skip(1).toList(),
  revision: 1,
);
Future<void> openDetail(
  WidgetTester tester, {
  String id = 'Business',
  bool small = false,
  VoidCallback? onSend,
  ValueChanged<String?>? onReturn,
}) async {
  tester.view.physicalSize = small
      ? const Size(320, 700)
      : const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'Manrope'),
      home: Scaffold(
        body: Builder(
          builder: (ctx) => TextButton(
            child: const Text('Open candidate'),
            onPressed: () async {
              final result = await Navigator.push<String>(
                ctx,
                MaterialPageRoute(
                  builder: (_) => MediaQuery(
                    data: MediaQueryData(
                      size: small ? const Size(320, 700) : const Size(390, 844),
                      textScaler: TextScaler.linear(small ? 1.6 : 1),
                    ),
                    child: CandidateDetailPage(
                      candidate: candidateExamples[id]!.first,
                      need: detailNeed(id),
                      onPreviewSent: onSend,
                    ),
                  ),
                ),
              );
              onReturn?.call(result);
            },
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open candidate'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Full page keeps invite and navigation fixed while portfolio opens labelled preview',
    (tester) async {
      var sends = 0;
      await openDetail(tester, onSend: () => sends++);
      expect(find.text('Detail kandidat'), findsOneWidget);
      expect(find.text('Tentang kandidat'), findsOneWidget);
      expect(
        find.text('Profil & skor contoh · bukan hasil AI.'),
        findsOneWidget,
      );
      final footer = tester.getTopLeft(
        find.byKey(const ValueKey('candidate-invite')),
      );
      final navigation = tester.getTopLeft(
        find.byKey(const ValueKey('student-navigation')),
      );
      await tester.drag(
        find.byKey(const ValueKey('candidate-detail-scroll')),
        const Offset(0, -1800),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('candidate-invite'))),
        footer,
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('student-navigation'))),
        navigation,
      );
      await tester.tap(find.byKey(const ValueKey('candidate-portfolio')));
      await tester.pumpAndSettle();
      expect(find.text('Portofolio contoh'), findsOneWidget);
      expect(
        find.textContaining('Tidak memuat file mahasiswa asli.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Tutup portofolio'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(sends, 0);
    },
  );
  testWidgets(
    'Cancel leaves unsent; explicit simulated confirmation is single-use and never accepts a member',
    (tester) async {
      var sends = 0;
      await openDetail(tester, onSend: () => sends++);
      final action = tester
          .widget<FilledButton>(find.byKey(const ValueKey('candidate-invite')))
          .onPressed!;
      action();
      action();
      await tester.pumpAndSettle();
      expect(find.text('Undang ke tim?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(sends, 0);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('candidate-invite')),
            )
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.byKey(const ValueKey('candidate-invite')));
      await tester.pumpAndSettle();
      final confirm = tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('candidate-invite-confirm')),
          )
          .onPressed!;
      confirm();
      confirm();
      await tester.pumpAndSettle();
      expect(find.text('Simulasi undangan terkirim'), findsOneWidget);
      expect(sends, 1);
      expect(find.byType(CandidateDetailPage), findsOneWidget);
      await tester.tap(find.text('Kembali ke profil'));
      await tester.pumpAndSettle();
      expect(find.text('Lihat undangan'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('candidate-invite')),
            )
            .onPressed,
        isNotNull,
      );
      expect(
        find.textContaining('Kandidat belum menjadi anggota tim.'),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'Preview pending survives Back and reopen inside recommendations',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: CandidateRecommendationsPage(need: detailNeed('Business')),
        ),
      );
      await tester.pumpAndSettle();
      final entry = find.byKey(
        const ValueKey('candidate-profile-Business-Ardi'),
      );
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('candidate-invite')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('candidate-invite-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kembali ke profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kembali ke rekomendasi'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.text('Lihat undangan'), findsOneWidget);
    },
  );
  testWidgets(
    'Detail navigation unwinds through saved team to actual Profile callback without writes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = MemoryTeams()..items = [detailNeed('Business')];
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
      addTearDown(teams.dispose);
      var profiles = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: StudentHomePage(
            profile: completeProfile,
            onProfile: () => profiles++,
            teams: teams,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Tim')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Cari anggota'));
      await tester.tap(find.text('Cari anggota'));
      await tester.pumpAndSettle();
      final entry = find.byKey(
        const ValueKey('candidate-profile-Business-Ardi'),
      );
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Profil')));
      await tester.pumpAndSettle();
      expect(profiles, 1);
      expect(find.byType(CandidateDetailPage), findsNothing);
      expect(find.byType(CandidateRecommendationsPage), findsNothing);
      expect(find.byType(MyTeamsPage), findsNothing);
      expect(repo.saves, 0);
    },
  );
  testWidgets(
    'Detail Tim from the save-preview path opens the team and retains acknowledged membership',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = MemoryTeams();
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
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
      await tester.ensureVisible(
        find.byKey(const ValueKey('home-detail-Business')),
      );
      await tester.tap(find.byKey(const ValueKey('home-detail-Business')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cari tim'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('team-name')),
        'Tim Rute',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('team-member-tab-1')),
      );
      await tester.tap(find.byKey(const ValueKey('team-member-tab-1')));
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('team-skill-Riset')),
      );
      await tester.tap(find.byKey(const ValueKey('team-skill-Riset')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat rekomendasi'));
      await tester.pumpAndSettle();
      final entry = find.byKey(
        const ValueKey('candidate-profile-Business-Ardi'),
      );
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Tim')));
      await tester.pumpAndSettle();
      expect(find.byType(MyTeamsPage), findsOneWidget);
      expect(find.byType(CreateTeamPage), findsNothing);
      expect(find.text('Tim Rute'), findsOneWidget);
      expect(repo.saves, 1);
      expect(find.text('1 anggota · Kamu pembuat tim'), findsOneWidget);
    },
  );
  testWidgets(
    'Small screen with large text supports portfolio and invite cancellation without overflow',
    (tester) async {
      await openDetail(tester, id: 'Research', small: true);
      await tester.ensureVisible(
        find.byKey(const ValueKey('candidate-portfolio')),
      );
      await tester.tap(find.byKey(const ValueKey('candidate-portfolio')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Tutup preview'));
      await tester.tap(find.text('Tutup preview'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('candidate-invite')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Batal'));
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('candidate-invite')).hitTestable(),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('nav-Lomba')).hitTestable(),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'Lomba from candidate detail preserves the existing explorer search through Tim',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = MemoryTeams()..items = [detailNeed('Business')];
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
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
      await tester.tap(find.byKey(const ValueKey('nav-Lomba')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'business');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Tim')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Cari anggota'));
      await tester.tap(find.text('Cari anggota'));
      await tester.pumpAndSettle();
      final entry = find.byKey(
        const ValueKey('candidate-profile-Business-Ardi'),
      );
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Lomba')));
      await tester.pumpAndSettle();
      expect(find.byType(CandidateDetailPage), findsNothing);
      expect(find.byType(MyTeamsPage), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'business',
      );
      expect(find.text('1 lomba'), findsOneWidget);
      expect(repo.saves, 0);
    },
  );
}
