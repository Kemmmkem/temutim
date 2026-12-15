import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/competition_preview.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/services/team_repository.dart';
import 'package:temutim/screens/create_team_page.dart';
import 'package:temutim/screens/student_home.dart';
import 'package:temutim/screens/my_teams_page.dart';

import 'student_home_test.dart' show completeProfile;

class MemoryTeams implements TeamRepository {
  List<TeamNeed> items = [];
  int saves = 0;
  Completer<List<TeamNeed>>? loadAck;
  bool fail = false;
  Completer<void>? ack;
  @override
  Future<List<TeamNeed>> load(String uid) async =>
      loadAck == null ? items : await loadAck!.future;
  @override
  Future<TeamNeed> save(String uid, TeamNeed need) async {
    saves++;
    if (ack != null) await ack!.future;
    if (fail) throw const TeamProblem('Koneksi terputus. Isianmu tetap ada.');
    final old = items
        .where((n) => n.competitionId == need.competitionId)
        .firstOrNull;
    if ((old?.revision ?? 0) != need.revision) {
      throw const TeamProblem('Kebutuhan berubah. Muat ulang.');
    }
    final saved = need.withRevision(need.revision + 1);
    items = [
      ...items.where((n) => n.competitionId != need.competitionId),
      saved,
    ];
    return saved;
  }
}

Future<void> form(
  WidgetTester tester,
  TeamWorkspace teams, {
  int index = 0,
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
          viewInsets: small
              ? const EdgeInsets.only(bottom: 260)
              : EdgeInsets.zero,
        ),
        child: CreateTeamPage(
          competition: competitionPreviews[index],
          teams: teams,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> fillRequiredMemberSkills(
  WidgetTester tester, {
  required int members,
}) async {
  for (var index = 1; index < members; index++) {
    final tab = find.byKey(ValueKey('team-member-tab-$index'));
    await tester.ensureVisible(tab);
    await tester.tap(tab);
    await tester.pump();
    final skill = find.byKey(const ValueKey('team-skill-Riset'));
    await tester.ensureVisible(skill);
    await tester.tap(skill);
    await tester.pump();
  }
}

void main() {
  test(
    'forMember isolates one slot while preserving the saved team identity',
    () {
      final source = TeamNeed(
        id: 'need-1',
        ownerUserId: 'owner-1',
        competitionId: 'Business',
        competitionCategory: 'Business case',
        name: 'Tim Slot',
        role: 'Riset & analisis',
        additionalMembers: 2,
        skills: const ['Analisis bisnis', 'Riset', 'Pitching'],
        memberSkills: const {
          'Anggota 1': ['Analisis bisnis'],
          'Anggota 2': ['Riset', 'Pitching'],
        },
        revision: 3,
      );

      final first = source.forMember(1);
      final second = source.forMember(2);

      expect(first.skills, ['Analisis bisnis']);
      expect(first.memberSkills, const {
        'Anggota 1': ['Analisis bisnis'],
      });
      expect(second.skills, ['Riset', 'Pitching']);
      expect(second.memberSkills, const {
        'Anggota 2': ['Riset', 'Pitching'],
      });
      expect(second.id, source.id);
      expect(second.ownerUserId, source.ownerUserId);
      expect(second.competitionId, source.competitionId);
      expect(second.revision, source.revision);

      final legacy = TeamNeed(
        competitionId: 'Business',
        name: 'Tim Lama',
        role: 'Riset & analisis',
        additionalMembers: 2,
        skills: const ['Riset'],
      );
      expect(legacy.forMember(2).skills, ['Riset']);
    },
  );

  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  test('Invalid member ranges, unknown roles and empty skills are rejected for all competitions', () {
    for (final id in teamOptions.keys) {
      final o = teamOptions[id]!;
      TeamNeed need(int count, {List<String>? skills, String? role}) =>
          TeamNeed(
            competitionId: id,
            name: 'Tim Uji',
            role: role ?? o.roles.first,
            additionalMembers: count,
            skills: skills ?? [o.skills.first],
          );
      expect(need(o.min - 1).isValid, isTrue);
      expect(need(o.max - 1).isValid, isTrue);
      expect(need(o.min - 2).isValid, isFalse);
      expect(need(o.max).isValid, isFalse);
      expect(need(o.min - 1, skills: []).isValid, isFalse);
      expect(need(o.min - 1, role: 'Admin').isValid, isFalse);
    }
  });
  testWidgets(
    'Real name, role, bounded stepper and skill selection control saving',
    (tester) async {
      final repo = MemoryTeams();
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
      addTearDown(teams.dispose);
      await form(tester, teams);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('team-save')))
            .onPressed,
        isNull,
      );
      await tester.enterText(
        find.byKey(const ValueKey('team-name')),
        'Tim Riset',
      );
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('team-role')));
      await tester.tap(find.byKey(const ValueKey('team-role')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Strategi bisnis'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Tambah anggota'));
      await tester.tap(find.byTooltip('Tambah anggota'));
      await tester.pump();
      await tester.tap(find.byTooltip('Tambah anggota'));
      await tester.pump();
      expect(find.text('4 anggota'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (w) => w is IconButton && w.tooltip == 'Tambah anggota',
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('team-skill-Analisis bisnis')),
      );
      await tester.tap(
        find.byKey(const ValueKey('team-skill-Analisis bisnis')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('team-skill-Pitching')));
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('team-save')))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('team-skill-Riset')));
      await tester.pump();
      await fillRequiredMemberSkills(tester, members: 4);
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pumpAndSettle();
      expect(repo.items.single.role, 'Strategi bisnis');
      expect(repo.items.single.additionalMembers, 4);
      expect(repo.items.single.skills, ['Riset']);
      expect(find.text('Kebutuhan tim siap'), findsOneWidget);
    },
  );
  testWidgets(
    'Save waits for acknowledgement and repeated activation cannot create duplicates',
    (tester) async {
      final repo = MemoryTeams()..ack = Completer<void>();
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
      addTearDown(teams.dispose);
      await form(tester, teams);
      await fillRequiredMemberSkills(tester, members: 2);
      await tester.enterText(
        find.byKey(const ValueKey('team-name')),
        'Tim Server',
      );
      await tester.pump();
      final action = tester
          .widget<FilledButton>(find.byKey(const ValueKey('team-save')))
          .onPressed!;
      action();
      action();
      await tester.pump();
      expect(repo.saves, 1);
      expect(teams.items, isEmpty);
      expect(find.text('Kebutuhan tim siap'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('team-save')))
            .onPressed,
        isNull,
      );
      repo.ack!.complete();
      await tester.pumpAndSettle();
      expect(teams.items.single.name, 'Tim Server');
      expect(find.text('Kebutuhan tim siap'), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup konfirmasi'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await form(tester, TeamWorkspace(uid: 'alice', repository: repo));
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('team-name')))
            .controller!
            .text,
        'Tim Server',
      );
    },
  );
  testWidgets('Failed save retains fields and allows a successful retry', (
    tester,
  ) async {
    final repo = MemoryTeams()..fail = true;
    final teams = TeamWorkspace(uid: 'alice', repository: repo);
    addTearDown(teams.dispose);
    await form(tester, teams);
    await fillRequiredMemberSkills(tester, members: 2);
    await tester.enterText(
      find.byKey(const ValueKey('team-name')),
      'Tim Offline',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('team-save')));
    await tester.pumpAndSettle();
    expect(teams.items, isEmpty);
    expect(find.text('Kebutuhan tim siap'), findsNothing);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('team-name')))
          .controller!
          .text,
      'Tim Offline',
    );
    repo.fail = false;
    await tester.tap(find.byKey(const ValueKey('team-save')));
    await tester.pumpAndSettle();
    expect(repo.items.single.name, 'Tim Offline');
    expect(repo.saves, 2);
  });
  testWidgets(
    'Home detail save opens real Tim list and returns to profile without covering routes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final teams = TeamWorkspace(uid: 'alice', repository: MemoryTeams());
      addTearDown(teams.dispose);
      var profileOpens = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: StudentHomePage(
            profile: completeProfile,
            onProfile: () => profileOpens++,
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
        'Tim Kolaborasi',
      );
      await tester.pump();
      await fillRequiredMemberSkills(tester, members: 2);
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat timmu'));
      await tester.pumpAndSettle();
      expect(find.byType(MyTeamsPage), findsOneWidget);
      expect(find.text('Tim Kolaborasi'), findsOneWidget);
      expect(find.text('1 anggota · Kamu pembuat tim'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('nav-Profil')));
      await tester.pumpAndSettle();
      expect(profileOpens, 1);
      expect(find.byType(MyTeamsPage), findsNothing);
      expect(find.byType(CreateTeamPage), findsNothing);
    },
  );
  testWidgets(
    'Small screen, large text and keyboard keep form scrollable without overflow',
    (tester) async {
      final teams = TeamWorkspace(uid: 'alice', repository: MemoryTeams());
      addTearDown(teams.dispose);
      await form(tester, teams, index: 2, small: true);
      await tester.ensureVisible(find.byKey(const ValueKey('team-name')));
      await tester.enterText(
        find.byKey(const ValueKey('team-name')),
        'Riset Bersama',
      );
      await tester.pump();
      await tester.drag(
        find.byKey(const ValueKey('team-form-scroll')),
        const Offset(0, -1800),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('team-save')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Typing during initial load hydrates untouched fields and the saved revision',
    (tester) async {
      final repo = MemoryTeams()..loadAck = Completer<List<TeamNeed>>();
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
      addTearDown(teams.dispose);
      await form(tester, teams);
      await tester.enterText(
        find.byKey(const ValueKey('team-name')),
        'Nama baru',
      );
      await tester.pump();
      final saved = TeamNeed(
        competitionId: 'Business',
        name: 'Nama lama',
        role: 'Pitching',
        additionalMembers: 4,
        skills: ['Riset'],
        revision: 4,
      );
      repo.items = [saved];
      repo.loadAck!.complete([saved]);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pumpAndSettle();
      expect(repo.items.single.name, 'Nama baru');
      expect(repo.items.single.role, 'Pitching');
      expect(repo.items.single.additionalMembers, 4);
      expect(repo.items.single.skills, ['Riset']);
      expect(repo.items.single.revision, 5);
    },
  );
  testWidgets(
    'Explicit reload after conflict fetches current server revision',
    (tester) async {
      final original = TeamNeed(
        competitionId: 'Business',
        name: 'Versi satu',
        role: 'Pitching',
        additionalMembers: 2,
        skills: ['Riset'],
        revision: 1,
      );
      final repo = MemoryTeams()..items = [original];
      final teams = TeamWorkspace(uid: 'alice', repository: repo);
      addTearDown(teams.dispose);
      await form(tester, teams);
      repo.items = [
        TeamNeed(
          competitionId: 'Business',
          name: 'Versi dua',
          role: 'Strategi bisnis',
          additionalMembers: 3,
          skills: ['Pitching'],
          revision: 2,
        ),
      ];
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pumpAndSettle();
      expect(find.text('Kebutuhan tim siap'), findsNothing);
      await tester.ensureVisible(find.text('Muat ulang kebutuhan'));
      await tester.tap(find.text('Muat ulang kebutuhan'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('team-name')))
            .controller!
            .text,
        'Versi dua',
      );
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pumpAndSettle();
      expect(repo.items.single.revision, 3);
      expect(find.text('Kebutuhan tim siap'), findsOneWidget);
    },
  );
  testWidgets('Explorer search survives form save, Tim and return to Lomba', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final teams = TeamWorkspace(uid: 'alice', repository: MemoryTeams());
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
    await tester.tap(find.text('Lihat detail lomba'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cari tim'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('team-name')),
      'Tim Jelajah',
    );
    await tester.pump();
    await fillRequiredMemberSkills(tester, members: 2);
    await tester.tap(find.byKey(const ValueKey('team-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat timmu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-Lomba')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'business',
    );
    expect(find.text('1 lomba'), findsOneWidget);
  });
}
