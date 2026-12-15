import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_activity.dart';
import 'package:temutim/screens/lecturer_needs_page.dart';
import 'package:temutim/screens/lecturer_home_page.dart';
import 'package:temutim/services/lecturer_activities.dart';

import 'lecturer_activity_test.dart' show MemoryActivities, sampleActivity;
import 'lecturer_entry_test.dart' show lecturerUser;

Future<void> hit(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> open(
  WidgetTester t,
  LecturerActivities c, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Manrope'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: LecturerNeedsPage(
        preview: true,
        user: lecturerUser,
        activities: c,
        initialKind: ActivityKind.scientific,
        today: DateTime(2026, 10, 16),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> detail(WidgetTester t) async {
  await t.enterText(
    find.byKey(const ValueKey('need-title')),
    'Kajian pembelajaran digital',
  );
  await t.enterText(
    find.byKey(const ValueKey('need-description')),
    'Menyiapkan kajian literatur bersama mahasiswa.',
  );
  t.testTextInput.hide();
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await hit(t, 'need-next');
}

Future<void> allocate(WidgetTester t, int count) async {
  await t.enterText(find.byKey(const ValueKey('need-count')), count.toString());
  FocusManager.instance.primaryFocus?.unfocus();
  t.testTextInput.hide();
  await t.pumpAndSettle();
  await hit(t, 'need-add-role');
  await t.enterText(find.byKey(const ValueKey('role-name')), 'Analisis data');
  await t.enterText(
    find.byKey(const ValueKey('role-quantity')),
    count.toString(),
  );
  FocusManager.instance.primaryFocus?.unfocus();
  t.testTextInput.hide();
  await t.pumpAndSettle();
  await hit(t, 'role-pick-skills');
  await t.enterText(
    find.byKey(const ValueKey('role-skill-search')),
    'Analisis data',
  );
  FocusManager.instance.primaryFocus?.unfocus();
  t.testTextInput.hide();
  await t.pumpAndSettle();
  await hit(t, 'role-skill-analisis-data');
  await hit(t, 'role-skills-done');
  await hit(t, 'role-done');
}

Future<void> chooseSchedule(
  WidgetTester t, {
  DateTime? start,
  DateTime? end,
}) async {
  final first = start ?? DateTime.utc(2026, 11, 2);
  final last = end ?? DateTime.utc(2026, 12, 14);
  await hit(t, 'need-day-${first.year}-${first.month}-${first.day}');
  await hit(t, 'need-day-${last.year}-${last.month}-${last.day}');
  final hours = find.byKey(const ValueKey('need-hours'));
  await t.ensureVisible(hours);
  await t.enterText(hours, '4');
  FocusManager.instance.primaryFocus?.unfocus();
  t.testTextInput.hide();
  await t.pumpAndSettle();
}

Future<void> time(WidgetTester t, {DateTime? today}) async {
  await detail(t);
  await allocate(t, 3);
  await hit(t, 'need-next');
  if (today == null) {
    await chooseSchedule(t);
  } else {
    final dates = activityDatePresets(today);
    await chooseSchedule(t, start: dates.first, end: dates.last);
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Required fields and quantity; backtracking retains inputs and custom hours across type changes',
    (t) async {
      final repo = MemoryActivities();
      final c = LecturerActivities(uid: lecturerUser.uid, repository: repo);
      addTearDown(c.dispose);
      await open(t, c);
      await hit(t, 'need-next');
      expect(find.text('Isi judul kegiatan.'), findsOneWidget);
      await detail(t);
      await hit(t, 'need-next');
      expect(
        find.text('Isi jumlah mahasiswa antara 1 dan 100.'),
        findsOneWidget,
      );
      await allocate(t, 3);
      expect(find.text('Analisis data'), findsWidgets);
      await hit(t, 'need-next');
      await t.ensureVisible(find.byKey(const ValueKey('need-hours')));
      await t.enterText(find.byKey(const ValueKey('need-hours')), '6');
      FocusManager.instance.primaryFocus?.unfocus();
      t.testTextInput.hide();
      await t.pumpAndSettle();
      await hit(t, 'need-step-0');
      expect(find.text('Kajian pembelajaran digital'), findsOneWidget);
      await hit(t, 'need-kind-community');
      await hit(t, 'need-next');
      expect(find.text('Analisis data'), findsWidgets);
      await hit(t, 'need-next');
      expect(find.text('Periode kegiatan'), findsOneWidget);
      expect(
        t
            .widget<TextFormField>(find.byKey(const ValueKey('need-hours')))
            .controller!
            .text,
        '6',
      );
      await hit(t, 'need-mode-Hybrid');
      await hit(t, 'need-day-2026-11-9');
      await hit(t, 'need-day-2026-12-7');
      await hit(t, 'need-next');
      expect(find.text('Ringkasan kebutuhan'), findsOneWidget);
      expect(find.text('9 Nov – 7 Des 2026'), findsWidgets);
      expect(c.items, isEmpty);
      expect(repo.writes, 0);
      await t.tap(find.byTooltip('Tutup ringkasan'));
      await t.pumpAndSettle();
      expect(find.text('Waktu pelaksanaan'), findsOneWidget);
      expect(find.text('Ringkasan kebutuhan'), findsNothing);
    },
  );
  testWidgets(
    'Save failure preserves ID and content; pending ACK blocks repeat save and back',
    (t) async {
      final repo = MemoryActivities()..fail = true;
      final c = LecturerActivities(uid: lecturerUser.uid, repository: repo);
      addTearDown(c.dispose);
      await open(t, c);
      await time(t);
      await hit(t, 'need-next');
      await hit(t, 'need-save');
      expect(find.text('Belum tersimpan. Coba lagi.'), findsOneWidget);
      expect(c.items, isEmpty);
      expect(repo.ids, 1);
      repo.fail = false;
      repo.pending = Completer<LecturerActivity>();
      await t.tap(find.byKey(const ValueKey('need-save')));
      await t.pump();
      expect(c.saving, true);
      expect(
        t
            .widget<FilledButton>(find.byKey(const ValueKey('need-save')))
            .onPressed,
        isNull,
      );
      await t.binding.handlePopRoute();
      await t.pump();
      expect(find.text('Ringkasan kebutuhan'), findsOneWidget);
      expect(repo.writes, 2);
      repo.pending!.complete(sampleActivity(id: 'activity-1'));
      await t.pumpAndSettle();
      expect(c.items.single.id, 'activity-1');
      expect(repo.ids, 1);
      expect(find.text('Ringkasan kebutuhan'), findsNothing);
    },
  );
  testWidgets(
    'Dirty exit can be canceled; small screen large text keeps all steps usable',
    (t) async {
      final c = LecturerActivities(
        uid: lecturerUser.uid,
        repository: MemoryActivities(),
      );
      addTearDown(c.dispose);
      await open(t, c, size: const Size(320, 568), scale: 1.8);
      await detail(t);
      expect(t.takeException(), isNull);
      await allocate(t, 2);
      await hit(t, 'need-next');
      await chooseSchedule(t);
      await hit(t, 'need-mode-Luring');
      expect(t.takeException(), isNull);
      await hit(t, 'need-next');
      expect(t.takeException(), isNull);
      await t.tap(find.byTooltip('Tutup ringkasan'));
      await t.pumpAndSettle();
      await hit(t, 'need-step-0');
      await t.tap(find.byTooltip('Kembali langkah'));
      await t.pumpAndSettle();
      expect(find.text('Keluar dari form?'), findsOneWidget);
      await t.tap(find.text('Lanjut mengisi'));
      await t.pumpAndSettle();
      expect(find.text('Kajian pembelajaran digital'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'Home chooser opens real form and acknowledged activity updates Home',
    (t) async {
      final repo = MemoryActivities();
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          home: LecturerHomePage(
            preview: true,
            user: lecturerUser,
            repository: repo,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Belum ada kegiatan'), findsOneWidget);
      await t.tap(find.text('Buat kebutuhan'));
      await t.pumpAndSettle();
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Lanjut'))
            .onPressed,
        isNull,
      );
      await hit(t, 'lecturer-choice-scientific');
      await t.tap(find.text('Lanjut'));
      await t.pumpAndSettle();
      final today = DateTime.now();
      await time(t, today: today);
      await hit(t, 'need-next');
      expect(repo.writes, 0);
      await hit(t, 'need-save');
      expect(find.byType(LecturerNeedsPage), findsNothing);
      expect(find.text('Rekomendasi'), findsOneWidget);
      await hit(t, 'lecturer-nav-Beranda');
      expect(find.text('1 kegiatan'), findsOneWidget);
      expect(repo.items[lecturerUser.uid]!.length, 1);
      expect(find.text('Kajian pembelajaran digital'), findsOneWidget);
    },
  );
  testWidgets(
    'Dismissed review cannot save and double cancel cannot discard form',
    (t) async {
      final repo = MemoryActivities();
      final c = LecturerActivities(uid: lecturerUser.uid, repository: repo);
      addTearDown(c.dispose);
      await open(t, c);
      await time(t);
      await hit(t, 'need-next');
      final save = t
          .widget<FilledButton>(find.byKey(const ValueKey('need-save')))
          .onPressed!;
      await t.binding.handlePopRoute();
      save();
      await t.pumpAndSettle();
      expect(repo.writes, 0);
      await hit(t, 'need-step-0');
      await t.tap(find.byTooltip('Kembali langkah'));
      await t.pumpAndSettle();
      final cancel = t
          .widget<TextButton>(find.widgetWithText(TextButton, 'Lanjut mengisi'))
          .onPressed!;
      cancel();
      cancel();
      await t.pumpAndSettle();
      expect(find.byType(LecturerNeedsPage), findsOneWidget);
      expect(find.text('Kajian pembelajaran digital'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'Small phone with keyboard keeps field and next action accessible',
    (t) async {
      final c = LecturerActivities(
        uid: lecturerUser.uid,
        repository: MemoryActivities(),
      );
      addTearDown(c.dispose);
      await open(t, c, size: const Size(320, 568), scale: 1.8);
      t.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(t.view.resetViewInsets);
      await t.showKeyboard(find.byKey(const ValueKey('need-title')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('lecturer-nav-Profil')), findsNothing);
      expect(
        find.byKey(const ValueKey('need-next')).hitTestable(),
        findsOneWidget,
      );
    },
  );
  testWidgets('Three Figma steps and review visual snapshots', (t) async {
    final c = LecturerActivities(
      uid: lecturerUser.uid,
      repository: MemoryActivities(),
    );
    addTearDown(c.dispose);
    await open(t, c);
    await t.runAsync(() async {
      final context = t.element(find.byType(LecturerNeedsPage));
      await Future.wait([
        for (final name in [
          'robot',
          'needs-arrowleft',
          'needs-calendardays',
          'lecturer-bookopen',
          'lecturer-handheart',
          'lecturer-house',
          'lecturer-mail',
          'lecturer-userround',
          'lecturer-x',
        ])
          precacheImage(AssetImage('assets/temutim/$name.png'), context),
      ]);
    });
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-needs-detail.png'),
    );
    await detail(t);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-needs-students-empty.png'),
    );
    await allocate(t, 3);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-needs-students.png'),
    );
    await hit(t, 'need-next');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-needs-time.png'),
    );
    await chooseSchedule(t);
    await hit(t, 'need-next');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-needs-review.png'),
    );
  });
}
