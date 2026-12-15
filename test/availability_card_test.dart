import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:temutim/services/competition_availability.dart';
import 'package:temutim/widgets/competition_availability_card.dart';

import 'support/memory_availability_store.dart';

class AvailabilityBackend extends Fake implements SharedPreferencesAsync {
  final values = <String, bool>{};
  @override
  Future<bool?> getBool(String key) async => values[key];
  @override
  Future<void> setBool(String key, bool value) async {
    values[key] = value;
  }
}

Future<void> openCard(
  WidgetTester tester,
  MemoryAvailabilityStore store, {
  String uid = 'student-a',
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Manrope'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: RepaintBoundary(
              key: const ValueKey('availability-preview'),
              child: CompetitionAvailabilityCard(
                uid: uid,
                scale: size.width / 390,
                store: store,
              ),
            ),
          ),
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
  test(
    'Availability defaults paused and persists separately for each account',
    () async {
      final backend = AvailabilityBackend(),
          store = LocalCompetitionAvailabilityStore(
            preferences: AvailabilityBackend(),
          );
      expect(await store.load('new-user'), isFalse);
      final first = LocalCompetitionAvailabilityStore(preferences: backend);
      await first.save('student-a', true);
      final reopened = LocalCompetitionAvailabilityStore(preferences: backend);
      expect(await reopened.load('student-a'), isTrue);
      expect(await reopened.load('student-b'), isFalse);
      await reopened.save('student-a', false);
      expect(await first.load('student-a'), isFalse);
      expect(backend.values, hasLength(1));
    },
  );
  testWidgets(
    'Card matches the paused/open Figma states and saves only once after acknowledgement',
    (tester) async {
      final store = MemoryAvailabilityStore();
      await openCard(tester, store);
      expect(find.text('Tidak menerima undangan'), findsOneWidget);
      await expectLater(
        find.byKey(const ValueKey('availability-preview')),
        matchesGoldenFile('previews/availability-paused.png'),
      );
      store.pendingSave = Completer<void>();
      final toggle = tester
          .widget<InkWell>(find.byKey(const ValueKey('availability-toggle')))
          .onTap!;
      toggle();
      toggle();
      await tester.pump();
      expect(store.writes, 1);
      expect(find.text('Tidak menerima undangan'), findsOneWidget);
      store.pendingSave!.complete();
      await tester.pumpAndSettle();
      expect(store.values['student-a'], isTrue);
      expect(find.text('Terbuka untuk lomba'), findsOneWidget);
      await expectLater(
        find.byKey(const ValueKey('availability-preview')),
        matchesGoldenFile('previews/availability-open.png'),
      );
      store.pendingSave = null;
      await tester.tap(find.byKey(const ValueKey('availability-toggle')));
      await tester.pumpAndSettle();
      expect(store.values['student-a'], isFalse);
    },
  );
  testWidgets('A failed save preserves the last acknowledged availability', (
    tester,
  ) async {
    final store = MemoryAvailabilityStore()
      ..values['student-a'] = true
      ..saveFailure = true;
    await openCard(tester, store);
    await tester.tap(find.byKey(const ValueKey('availability-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Terbuka untuk lomba'), findsOneWidget);
    expect(store.values['student-a'], isTrue);
    expect(
      find.text('Ketersediaan belum tersimpan. Coba lagi.'),
      findsOneWidget,
    );
    store.saveFailure = false;
    await tester.tap(find.byKey(const ValueKey('availability-toggle')));
    await tester.pumpAndSettle();
    expect(store.values['student-a'], isFalse);
  });
  testWidgets(
    'A failed load cannot overwrite saved availability; rapid retry reads once',
    (tester) async {
      final store = MemoryAvailabilityStore()..loadFailure = true;
      await openCard(tester, store);
      expect(
        tester
            .widget<InkWell>(find.byKey(const ValueKey('availability-toggle')))
            .onTap,
        isNull,
      );
      expect(store.writes, 0);
      store.loadFailure = false;
      final retry = tester
          .widget<TextButton>(
            find.widgetWithText(TextButton, 'Muat ulang ketersediaan'),
          )
          .onPressed!;
      retry();
      retry();
      await tester.pumpAndSettle();
      expect(store.reads, 2);
      expect(find.text('Tidak menerima undangan'), findsOneWidget);
    },
  );
  testWidgets(
    'Switching accounts cannot display a late result from the previous account',
    (tester) async {
      final old = MemoryAvailabilityStore()..pendingLoad = Completer<bool>();
      final current = MemoryAvailabilityStore();
      Widget page(String uid, MemoryAvailabilityStore store) => MaterialApp(
        home: Scaffold(
          body: CompetitionAvailabilityCard(uid: uid, scale: 1, store: store),
        ),
      );
      await tester.pumpWidget(page('old-user', old));
      await tester.pump();
      await tester.pumpWidget(page('new-user', current));
      await tester.pumpAndSettle();
      old.pendingLoad!.complete(true);
      await tester.pumpAndSettle();
      expect(find.text('Tidak menerima undangan'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('availability-toggle')));
      await tester.pumpAndSettle();
      expect(current.values['new-user'], isTrue);
      expect(old.writes, 0);
    },
  );
  testWidgets(
    'Closing a pending save is safe; small screen with large text does not overflow',
    (tester) async {
      final store = MemoryAvailabilityStore();
      await openCard(tester, store, size: const Size(320, 568), textScale: 1.8);
      expect(tester.takeException(), isNull);
      store.pendingSave = Completer<void>();
      await tester.tap(find.byKey(const ValueKey('availability-toggle')));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      store.pendingSave!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
