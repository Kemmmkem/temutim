import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/candidate_preview.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/screens/candidate_recommendations_page.dart';
import 'package:temutim/screens/create_team_page.dart';
import 'package:temutim/screens/my_teams_page.dart';
import 'package:temutim/services/team_repository.dart';

import 'team_need_test.dart' show MemoryTeams, fillRequiredMemberSkills, form;

TeamNeed need(String id, List<String> skills) => TeamNeed(
  competitionId: id,
  name: 'Tim tersimpan',
  role: teamOptions[id]!.roles.first,
  additionalMembers: teamOptions[id]!.min - 1,
  skills: skills,
  revision: 1,
);
Future<void> openRecommendations(
  WidgetTester tester,
  TeamNeed team, {
  bool small = false,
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
      home: MediaQuery(
        data: MediaQueryData(
          size: small ? const Size(320, 700) : const Size(390, 844),
          textScaler: TextScaler.linear(small ? 1.6 : 1),
        ),
        child: CandidateRecommendationsPage(need: team),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder candidates() => find.byWidgetPredicate(
  (w) =>
      w is Container &&
      w.key is ValueKey<String> &&
      (w.key as ValueKey<String>).value.startsWith('candidate-') &&
      (w.key as ValueKey<String>).value != 'candidate-empty',
);
void main() {
  test('recommendations hide zero scores and show scores from one upward', () {
    final need = TeamNeed(
      competitionId: 'Business',
      name: 'Tim Cocok',
      role: 'Riset & analisis',
      additionalMembers: 2,
      skills: const ['Analisis bisnis', 'Pitching'],
    );
    const zero = CandidatePreview(
      id: 'zero',
      name: 'Tanpa Kecocokan',
      initials: 'TK',
      programme: 'UPI',
      score: 0,
      skills: ['Backend'],
      skillWidths: [80],
      reason: '',
      experience: '',
      portfolio: '',
      hasCompetitionExperience: false,
    );
    const positive = CandidatePreview(
      id: 'positive',
      name: 'Ada Kecocokan',
      initials: 'AK',
      programme: 'UPI',
      score: 0,
      skills: ['Pitching'],
      skillWidths: [80],
      reason: '',
      experience: '',
      portfolio: '',
      hasCompetitionExperience: false,
    );

    expect(zero.isVisibleRecommendation(need), false);
    expect(zero.matchScore(need), 0);
    expect(positive.isVisibleRecommendation(need), true);
    expect(positive.matchScore(need) >= 1, true);
  });

  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Recommendations score and explain candidates for the selected member slot',
    (tester) async {
      final team = TeamNeed(
        competitionId: 'Business',
        name: 'Tim per posisi',
        role: teamOptions['Business']!.roles.first,
        additionalMembers: 2,
        skills: const ['Analisis bisnis', 'Riset', 'Pitching'],
        memberSkills: const {
          'Anggota 1': ['Analisis bisnis'],
          'Anggota 2': ['Riset', 'Pitching'],
        },
        revision: 1,
      );
      await openRecommendations(tester, team);

      expect(
        find.byKey(const ValueKey('recommendation-member-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('recommendation-member-2')),
        findsOneWidget,
      );
      expect(find.textContaining('Kebutuhan Anggota 1'), findsOneWidget);
      expect(find.text('Analisis bisnis'), findsWidgets);
      expect(find.text('Kebutuhan anggota yang didukung'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('candidate-Business-Ardi')),
          matching: find.text('100/100'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('recommendation-member-2')));
      await tester.pump();

      expect(find.textContaining('Kebutuhan Anggota 2'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('candidate-Business-Salsa')),
          matching: find.text('100/100'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('candidate-Business-Ardi')),
          matching: find.text('50/100'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Filters use saved needs and fixture experience, and empty can reset',
    (tester) async {
      await openRecommendations(
        tester,
        need('Business', ['Analisis bisnis', 'Pitching']),
      );
      expect(candidates(), findsNWidgets(3));
      expect(find.text('100/100'), findsOneWidget);
      expect(
        find.text('Kebutuhan Anggota 1\nAnalisis bisnis · Pitching'),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('candidate-filter-Skill relevan')),
      );
      await tester.pump();
      expect(candidates(), findsNWidgets(2));
      expect(find.text('Bima Ramadhan'), findsNothing);
      await tester.tap(
        find.byKey(const ValueKey('candidate-filter-Pengalaman tercatat')),
      );
      await tester.pump();
      expect(candidates(), findsOneWidget);
      expect(find.text('Ardi Pratama'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await openRecommendations(tester, need('Business', ['Backend']));
      await tester.tap(
        find.byKey(const ValueKey('candidate-filter-Skill relevan')),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('candidate-empty')), findsOneWidget);
      await tester.tap(find.text('Tampilkan semua contoh'));
      await tester.pump();
      expect(candidates(), findsNWidgets(3));
    },
  );
  testWidgets('Empty live matching does not require lecturer readiness', (
    tester,
  ) async {
    await openRecommendations(tester, need('Business', ['Backend']));
    await tester.tap(
      find.byKey(const ValueKey('candidate-filter-Skill relevan')),
    );
    await tester.pump();

    expect(find.textContaining('kesiapan dicari'), findsNothing);
    expect(
      find.textContaining('mahasiswa lain menyimpan profil'),
      findsOneWidget,
    );
  });
  testWidgets(
    'Full candidate detail returns without resetting filter or scroll and repeated taps open one page',
    (tester) async {
      await openRecommendations(
        tester,
        need('Tech', ['Desain', 'Pemrograman']),
      );
      await tester.tap(
        find.byKey(const ValueKey('candidate-filter-Skill relevan')),
      );
      await tester.pump();
      final button = find.byKey(const ValueKey('candidate-profile-Tech-Raka'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      final scroll = tester
          .widget<SingleChildScrollView>(
            find.byKey(const ValueKey('recommendations-scroll')),
          )
          .controller!;
      final offset = scroll.offset;
      final action = tester.widget<TextButton>(button).onPressed!;
      action();
      action();
      await tester.pumpAndSettle();
      expect(find.text('Detail kandidat'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Tentang kandidat'), findsOneWidget);
      expect(
        find.text('Profil & skor contoh · bukan hasil AI.'),
        findsOneWidget,
      );
      expect(find.text('Undang ke Tim'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali ke rekomendasi'));
      await tester.pumpAndSettle();
      expect(scroll.offset, offset);
      expect(candidates(), findsNWidgets(2));
    },
  );
  testWidgets(
    'Save acknowledgement gates preview; edit returns to the same saved form without another write',
    (tester) async {
      final repo = MemoryTeams()..ack = Completer<void>();
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
      addTearDown(teams.dispose);
      await form(tester, teams);
      await fillRequiredMemberSkills(tester, members: 2);
      await tester.enterText(
        find.byKey(const ValueKey('team-name')),
        'Tim Pratinjau',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pump();
      expect(find.text('Lihat rekomendasi'), findsNothing);
      expect(repo.saves, 1);
      repo.ack!.complete();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat rekomendasi'));
      await tester.pumpAndSettle();
      expect(find.byType(CandidateRecommendationsPage), findsOneWidget);
      expect(repo.saves, 1);
      await tester.tap(find.byKey(const ValueKey('recommendations-edit')));
      await tester.pumpAndSettle();
      expect(find.byType(CandidateRecommendationsPage), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('team-name')))
            .controller!
            .text,
        'Tim Pratinjau',
      );
      expect(repo.saves, 1);
      expect(teams.items.single.revision, 1);
    },
  );
  testWidgets(
    'Tim entry is guarded and Ubah kebutuhan opens correct form with no covering preview',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = MemoryTeams()
        ..items = [
          need('Research', ['Penulisan', 'Presentasi']),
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
      final entry = find.byKey(const ValueKey('recommend-team-Research'));
      await tester.ensureVisible(entry);
      final action = tester.widget<FilledButton>(entry).onPressed!;
      action();
      action();
      await tester.pumpAndSettle();
      expect(find.byType(CandidateRecommendationsPage), findsOneWidget);
      expect(find.text('Nisa Aulia'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('recommendations-edit')));
      await tester.pumpAndSettle();
      expect(find.byType(CandidateRecommendationsPage), findsNothing);
      expect(find.byType(CreateTeamPage), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('team-name')))
            .controller!
            .text,
        'Tim tersimpan',
      );
      expect(repo.saves, 0);
      await tester.tap(find.byTooltip('Kembali ke Detail Lomba'));
      await tester.pumpAndSettle();
      expect(find.byType(MyTeamsPage), findsOneWidget);
    },
  );
  testWidgets(
    'Long real needs, small screen, large text and full candidate detail remain usable',
    (tester) async {
      await openRecommendations(
        tester,
        need('Research', teamSkillCatalog.take(10).toList()),
        small: true,
      );
      expect(
        find.byKey(const ValueKey('recommendations-edit')).hitTestable(),
        findsOneWidget,
      );
      final button = find.byKey(
        const ValueKey('candidate-profile-Research-Nisa'),
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kembali ke rekomendasi'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('recommendations-edit')).hitTestable(),
        findsOneWidget,
      );
    },
  );
  test('Example sets are isolated per competition and exact overlap is not a generated score', () {
    expect(
      candidateExamples['Business']!.map((c) => c.id),
      everyElement(startsWith('Business-')),
    );
    expect(candidateExamples['Tech']!.first.score, 94);
    expect(
      candidateExamples['Business']!.first.relevantTo(['Desain UI/UX']),
      isFalse,
    );
    expect(
      candidateExamples['Business']!.first.relevantTo(['  PITCHING  ']),
      isTrue,
    );
  });
}
