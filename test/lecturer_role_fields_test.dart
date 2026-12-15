import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_role_catalog.dart';
import 'package:temutim/screens/lecturer_needs_page.dart';
import 'package:temutim/services/lecturer_activities.dart';

import 'lecturer_activity_test.dart' show MemoryActivities;
import 'lecturer_entry_test.dart' show lecturerUser;
import 'lecturer_needs_flow_test.dart' show open, detail, hit;

Future<void> total(WidgetTester t, String n) async {
  await t.enterText(find.byKey(const ValueKey('need-count')), n);
  FocusManager.instance.primaryFocus?.unfocus();
  t.testTextInput.hide();
  await t.pumpAndSettle();
}

Future<void> addRole(
  WidgetTester t, {
  String title = 'Pendamping',
  String count = '7',
  String skill = 'komunikasi',
}) async {
  await hit(t, 'need-add-role');
  await t.enterText(find.byKey(const ValueKey('role-name')), title);
  await t.enterText(find.byKey(const ValueKey('role-quantity')), count);
  FocusManager.instance.primaryFocus?.unfocus();
  t.testTextInput.hide();
  await t.pumpAndSettle();
  await hit(t, 'role-pick-skills');
  await t.enterText(
    find.byKey(const ValueKey('role-skill-search')),
    lecturerSkills[skill]!,
  );
  FocusManager.instance.primaryFocus?.unfocus();
  t.testTextInput.hide();
  await t.pumpAndSettle();
  await hit(t, 'role-skill-$skill');
  await hit(t, 'role-skills-done');
  await hit(t, 'role-done');
}

void main() {
  testWidgets(
    'Reducing7to3 permits downward edits3+2+2to1+1+1 without deleting groups',
    (t) async {
      final c = LecturerActivities(
        uid: lecturerUser.uid,
        repository: MemoryActivities(),
      );
      addTearDown(c.dispose);
      await open(t, c);
      await detail(t);
      await total(t, '7');
      await addRole(t, title: 'Riset', count: '3', skill: 'riset');
      await addRole(t, title: 'Analisis', count: '2', skill: 'analisis-data');
      await addRole(t, title: 'Penulisan', count: '2', skill: 'penulisan');
      await total(t, '3');
      for (final name in ['Riset', 'Analisis', 'Penulisan']) {
        await t.ensureVisible(find.byTooltip('Ubah peran $name'));
        await t.tap(find.byTooltip('Ubah peran $name'));
        await t.pumpAndSettle();
        await t.enterText(find.byKey(const ValueKey('role-quantity')), '1');
        FocusManager.instance.primaryFocus?.unfocus();
        t.testTextInput.hide();
        await t.pumpAndSettle();
        await hit(t, 'role-done');
        expect(find.byKey(const ValueKey('role-quantity')), findsNothing);
      }
      expect(find.text('3 dari 3 mahasiswa sudah ditentukan'), findsOneWidget);
      await hit(t, 'need-next');
      expect(find.text('Waktu pelaksanaan'), findsOneWidget);
    },
  );
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Numeric7students supports one role with7people; total reduction preserves role',
    (t) async {
      final c = LecturerActivities(
        uid: lecturerUser.uid,
        repository: MemoryActivities(),
      );
      addTearDown(c.dispose);
      await open(t, c);
      await detail(t);
      expect(find.byKey(const ValueKey('need-count')), findsOneWidget);
      expect(
        find.text(
          'Isi jumlah mahasiswa untuk melihat\nkomposisi peran yang dibutuhkan.',
        ),
        findsOneWidget,
      );
      await total(t, '7');
      await addRole(t);
      expect(find.text('7 dari 7 mahasiswa sudah ditentukan'), findsOneWidget);
      await total(t, '5');
      expect(find.textContaining('melebihi jumlah'), findsOneWidget);
      expect(find.text('Pendamping'), findsOneWidget);
      await hit(t, 'need-next');
      expect(find.text('Kebutuhan mahasiswa'), findsOneWidget);
      await total(t, '7');
      await hit(t, 'need-next');
      expect(find.text('Waktu pelaksanaan'), findsOneWidget);
    },
  );
  testWidgets(
    'Seven people can be split3+2+2; switching type preserves assignments',
    (t) async {
      final c = LecturerActivities(
        uid: lecturerUser.uid,
        repository: MemoryActivities(),
      );
      addTearDown(c.dispose);
      await open(t, c);
      await detail(t);
      await total(t, '7');
      await addRole(t, title: 'Riset', count: '3', skill: 'kajian-literatur');
      await addRole(t, title: 'Analisis', count: '2', skill: 'analisis-data');
      await addRole(t, title: 'Penulisan', count: '2', skill: 'penulisan');
      expect(find.text('7 dari 7 mahasiswa sudah ditentukan'), findsOneWidget);
      await hit(t, 'need-step-0');
      await hit(t, 'need-kind-community');
      await hit(t, 'need-next');
      expect(find.text('Riset'), findsOneWidget);
      await hit(t, 'need-next');
      expect(find.text('Periode kegiatan'), findsOneWidget);
    },
  );
  testWidgets(
    'Role editor and skill search support small phone large text and keyboard',
    (t) async {
      final c = LecturerActivities(
        uid: lecturerUser.uid,
        repository: MemoryActivities(),
      );
      addTearDown(c.dispose);
      await open(t, c, size: const Size(320, 568), scale: 1.8);
      await detail(t);
      await total(t, '7');
      await hit(t, 'need-add-role');
      await hit(t, 'role-suggestion-0');
      await t.enterText(find.byKey(const ValueKey('role-quantity')), '8');
      FocusManager.instance.primaryFocus?.unfocus();
      t.testTextInput.hide();
      await t.pumpAndSettle();
      await hit(t, 'role-done');
      expect(
        find.text('Maksimal 7 mahasiswa tersedia untuk peran ini.'),
        findsOneWidget,
      );
      await t.enterText(find.byKey(const ValueKey('role-quantity')), '7');
      FocusManager.instance.primaryFocus?.unfocus();
      t.testTextInput.hide();
      await t.pumpAndSettle();
      await hit(t, 'role-pick-skills');
      t.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(t.view.resetViewInsets);
      await t.enterText(
        find.byKey(const ValueKey('role-skill-search')),
        'Statistika',
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      FocusManager.instance.primaryFocus?.unfocus();
      t.testTextInput.hide();
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      await hit(t, 'role-skill-statistika');
      await hit(t, 'role-skills-done');
      await hit(t, 'role-done');
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'Editing role retains its order; delete and canceled skill choices preserve other roles',
    (t) async {
      final c = LecturerActivities(
        uid: lecturerUser.uid,
        repository: MemoryActivities(),
      );
      addTearDown(c.dispose);
      await open(t, c);
      await detail(t);
      await total(t, '7');
      await addRole(t, title: 'Riset', count: '3', skill: 'riset');
      await addRole(t, title: 'Dokumentasi', count: '4', skill: 'dokumentasi');
      await t.ensureVisible(find.byTooltip('Ubah peran Riset'));
      await t.tap(find.byTooltip('Ubah peran Riset'));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const ValueKey('role-name')),
        'Riset lapangan',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      t.testTextInput.hide();
      await t.pumpAndSettle();
      await hit(t, 'role-pick-skills');
      await t.tap(find.byTooltip('Tutup pilihan skill'));
      await t.pumpAndSettle();
      await hit(t, 'role-done');
      expect(find.text('Riset lapangan'), findsOneWidget);
      expect(find.text('Dokumentasi'), findsWidgets);
      await t.ensureVisible(find.byTooltip('Hapus peran Dokumentasi'));
      await t.tap(find.byTooltip('Hapus peran Dokumentasi'));
      await t.pumpAndSettle();
      expect(find.text('3 dari 7 mahasiswa sudah ditentukan'), findsOneWidget);
      expect(find.text('Riset lapangan'), findsOneWidget);
    },
  );
  testWidgets('Both kinds students step empty and filled visual snapshots', (
    t,
  ) async {
    final c = LecturerActivities(
      uid: lecturerUser.uid,
      repository: MemoryActivities(),
    );
    addTearDown(c.dispose);
    await open(t, c);
    await detail(t);
    await t.runAsync(() async {
      final ctx = t.element(find.byType(LecturerNeedsPage));
      await Future.wait([
        for (final name in [
          'robot',
          'needs-arrowleft',
          'lecturer-house',
          'lecturer-bookopen',
          'lecturer-mail',
          'lecturer-userround',
          'lecturer-x',
          'team-pencil',
        ])
          precacheImage(AssetImage('assets/temutim/$name.png'), ctx),
      ]);
    });
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-role-empty.png'),
    );
    await total(t, '7');
    await hit(t, 'need-add-role');
    await t.runAsync(() async {
      final ctx = t.element(find.byType(LecturerNeedsPage));
      await precacheImage(
        const AssetImage('assets/temutim/team-pencil.png'),
        ctx,
      );
    });
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-role-scientific-options.png'),
    );
    await t.tap(find.byTooltip('Tutup peran'));
    await t.pumpAndSettle();
    await addRole(t, title: 'Riset', count: '3', skill: 'kajian-literatur');
    await addRole(
      t,
      title: 'Analisis data',
      count: '2',
      skill: 'analisis-data',
    );
    await addRole(t, title: 'Penulisan', count: '2', skill: 'penulisan');
    await t.drag(
      find.byKey(const ValueKey('need-scroll')),
      const Offset(0, 900),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-role-seven.png'),
    );
    await hit(t, 'need-step-0');
    await hit(t, 'need-kind-community');
    await hit(t, 'need-next');
    await t.ensureVisible(find.byTooltip('Ubah peran Riset'));
    await t.tap(find.byTooltip('Ubah peran Riset'));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-role-community-options.png'),
    );
  });
  testWidgets(
    'Visited time step cannot bypass changed allocation through step chips',
    (t) async {
      final c = LecturerActivities(
        uid: lecturerUser.uid,
        repository: MemoryActivities(),
      );
      addTearDown(c.dispose);
      await open(t, c);
      await detail(t);
      await total(t, '7');
      await addRole(t);
      await hit(t, 'need-next');
      await hit(t, 'need-step-1');
      await total(t, '5');
      await hit(t, 'need-step-0');
      await hit(t, 'need-step-2');
      expect(find.text('Kebutuhan mahasiswa'), findsOneWidget);
      expect(find.textContaining('melebihi jumlah'), findsOneWidget);
      expect(c.items, isEmpty);
    },
  );
}
