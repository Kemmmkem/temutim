import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/services/lecturer_activities.dart';

import 'lecturer_activity_test.dart' show MemoryActivities;
import 'lecturer_entry_test.dart' show lecturerUser;
import 'lecturer_needs_flow_test.dart' as flow;

Future<void> schedule(
  WidgetTester t, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  final c = LecturerActivities(
    uid: lecturerUser.uid,
    repository: MemoryActivities(),
  );
  addTearDown(c.dispose);
  await flow.open(t, c, size: size, scale: scale);
  await flow.detail(t);
  await flow.allocate(t, 3);
  await flow.hit(t, 'need-next');
}

Future<void> hours(WidgetTester t, String value) async {
  final f = find.byKey(const ValueKey('need-hours'));
  await t.ensureVisible(f);
  await t.enterText(f, value);
  FocusManager.instance.primaryFocus?.unfocus();
  t.testTextInput.hide();
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Time uses inline consecutive Indonesian months and requires explicit schedule',
    (t) async {
      await schedule(t);
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Desember 2026'), findsOneWidget);
      expect(find.text('Tanggal mulai – Tanggal selesai'), findsOneWidget);
      expect(find.text('Mulai'), findsOneWidget);
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(
        t
            .widget<FilledButton>(find.byKey(const ValueKey('need-next')))
            .onPressed,
        isNull,
      );
      await flow.hit(t, 'need-day-2026-11-2');
      expect(
        t
            .widget<FilledButton>(find.byKey(const ValueKey('need-next')))
            .onPressed,
        isNull,
      );
      await flow.hit(t, 'need-day-2026-12-18');
      await hours(t, '11');
      await flow.hit(t, 'need-mode-Hybrid');
      await flow.hit(t, 'need-next');
      expect(find.text('Ringkasan kebutuhan'), findsOneWidget);
      expect(find.text('2 Nov – 18 Des 2026'), findsWidgets);
      expect(find.text('11 jam per minggu'), findsOneWidget);
    },
  );
  testWidgets(
    'Earlier date restarts selection; schedule survives type switch and review',
    (t) async {
      await schedule(t);
      await flow.hit(t, 'need-day-2026-11-10');
      await flow.hit(t, 'need-day-2026-11-5');
      expect(
        find.text('Pilih tanggal mulai dan selesai dahulu.'),
        findsOneWidget,
      );
      await flow.hit(t, 'need-day-2026-12-20');
      await hours(t, '8');
      await flow.hit(t, 'need-step-0');
      await flow.hit(t, 'need-kind-community');
      await flow.hit(t, 'need-step-2');
      await flow.hit(t, 'need-next');
      expect(find.text('5 Nov – 20 Des 2026'), findsWidgets);
      expect(find.text('8 jam per minggu'), findsOneWidget);
      expect(find.text('Pengabdian · 3 mahasiswa'), findsWidgets);
      await t.tap(find.byTooltip('Tutup ringkasan'));
      await t.pumpAndSettle();
      expect(find.text('Waktu pelaksanaan'), findsOneWidget);
    },
  );
  testWidgets(
    'Hours bounds and same-day schedule; small screen keyboard stays usable',
    (t) async {
      await schedule(t, size: const Size(320, 568), scale: 1.8);
      await flow.hit(t, 'need-day-2026-11-2');
      await flow.hit(t, 'need-day-2026-11-2');
      for (final value in ['0', '169']) {
        await hours(t, value);
        expect(
          find.text('Isi antara 1 dan 168 jam per minggu.'),
          findsOneWidget,
        );
        expect(
          t
              .widget<FilledButton>(find.byKey(const ValueKey('need-next')))
              .onPressed,
          isNull,
        );
      }
      await hours(t, '168');
      t.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(t.view.resetViewInsets);
      await t.showKeyboard(find.byKey(const ValueKey('need-hours')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('need-next')).hitTestable(),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('lecturer-nav-Profil')), findsNothing);
    },
  );
  testWidgets('Inline calendar and time fields visual reference states', (
    t,
  ) async {
    await schedule(t);
    await t.runAsync(() async {
      final context = t.element(find.byType(Scaffold).first);
      await Future.wait([
        for (final name in [
          'robot',
          'needs-arrowleft',
          'needs-calendardays',
          'lecturer-bookopen',
          'lecturer-house',
          'lecturer-mail',
          'lecturer-userround',
        ])
          precacheImage(AssetImage('assets/temutim/$name.png'), context),
      ]);
    });
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-schedule-empty.png'),
    );
    await t.ensureVisible(find.byKey(const ValueKey('need-month-2026-12')));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-schedule-december.png'),
    );
    await t.ensureVisible(find.byKey(const ValueKey('need-hours')));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-schedule-fields.png'),
    );
  });
}
