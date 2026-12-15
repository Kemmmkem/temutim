import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/services/team_repository.dart';

import 'team_need_test.dart' show MemoryTeams, fillRequiredMemberSkills, form;

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Search finds wider skills and filtering never removes selected skills',
    (tester) async {
      final repo = MemoryTeams();
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
      addTearDown(teams.dispose);
      await form(tester, teams);
      await tester.enterText(
        find.byKey(const ValueKey('team-name')),
        'Tim Lintas Skill',
      );
      await tester.pump();
      final search = find.byKey(const ValueKey('team-skill-search'));
      await tester.ensureVisible(search);
      await tester.enterText(search, 'data');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('team-skill-Analisis data')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('team-skill-Visualisasi data')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('team-skill-Pitching')), findsNothing);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('team-skill-Analisis data')),
      );
      await tester.tap(find.byKey(const ValueKey('team-skill-Analisis data')));
      await tester.pump();
      await tester.ensureVisible(search);
      await tester.enterText(search, 'ui/ux');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('team-skill-Desain UI/UX')),
      );
      await tester.tap(find.byKey(const ValueKey('team-skill-Desain UI/UX')));
      await tester.pump();
      await tester.ensureVisible(search);
      await tester.enterText(search, 'zzzz');
      await tester.pumpAndSettle();
      expect(
        find.text('Skill tidak ditemukan. Coba kata lain.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Hapus pencarian skill'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('team-skill-Keuangan')), findsOneWidget);
      await fillRequiredMemberSkills(tester, members: 2);
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pumpAndSettle();
      expect(repo.items.single.skills.toSet(), {
        'Analisis bisnis',
        'Pitching',
        'Riset',
        'Analisis data',
        'Desain UI/UX',
      });
      expect(find.text('Kebutuhan tim siap'), findsOneWidget);
    },
  );
  testWidgets(
    'Ten skills can be selected and saved, while the eleventh has a clear limit',
    (tester) async {
      final repo = MemoryTeams();
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
      addTearDown(teams.dispose);
      await form(tester, teams);
      await tester.enterText(
        find.byKey(const ValueKey('team-name')),
        'Tim Lengkap',
      );
      await tester.pump();
      final extra = teamSkillCatalog
          .where((skill) => !['Analisis bisnis', 'Pitching'].contains(skill))
          .take(8);
      for (final skill in extra) {
        final chip = find.byKey(ValueKey('team-skill-$skill'));
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pump();
      }
      expect(find.text('10/10 skill Anggota 1'), findsOneWidget);
      final eleventh = find.byKey(const ValueKey('team-skill-Editing video'));
      await tester.ensureVisible(eleventh);
      await tester.tap(eleventh);
      await tester.pump();
      expect(
        find.text('Pilih maksimal 10 skill untuk anggota ini.'),
        findsOneWidget,
      );
      await fillRequiredMemberSkills(tester, members: 2);
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pumpAndSettle();
      expect(repo.items.single.skills.length, 10);
      expect(repo.items.single.skills.contains('Editing video'), isFalse);
    },
  );
  test('Old selections remain valid; unknown or over-limit skills cannot be submitted', () {
    for (final entry in teamOptions.entries) {
      TeamNeed need(List<String> skills) => TeamNeed(
        competitionId: entry.key,
        name: 'Tim Lama',
        role: entry.value.roles.first,
        additionalMembers: entry.value.min - 1,
        skills: skills,
      );
      expect(need(entry.value.skills).isValid, isTrue);
      expect(need(teamSkillCatalog.take(10).toList()).isValid, isTrue);
      expect(need(teamSkillCatalog.take(11).toList()).isValid, isFalse);
      expect(need(['Administrator']).isValid, isFalse);
    }
  });
}
