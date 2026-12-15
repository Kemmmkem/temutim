import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/competition_explore_page.dart';
import 'package:temutim/screens/competition_detail_page.dart';

import 'student_home_test.dart' show openHome;

Future<void> openExplorer(WidgetTester tester) async {
  await openHome(tester);
  await tester.tap(find.byKey(const ValueKey('nav-Lomba')));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Both entry points open one dedicated explorer and selecting Lomba again does not stack routes',
    (tester) async {
      await openExplorer(tester);
      expect(find.byType(CompetitionExplorePage), findsOneWidget);
      expect(find.text('3 lomba'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('nav-Lomba')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Mulai dari lombanya.'), findsOneWidget);
      expect(find.byType(CompetitionExplorePage), findsNothing);
      final activate = tester
          .widget<InkWell>(
            find
                .descendant(
                  of: find.byKey(const ValueKey('home-hero')),
                  matching: find.byType(InkWell),
                )
                .first,
          )
          .onTap!;
      activate();
      activate();
      await tester.pumpAndSettle();
      expect(find.byType(CompetitionExplorePage), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Mulai dari lombanya.'), findsOneWidget);
    },
  );
  testWidgets(
    'Real name search combines with type, updates count, and reset clears an empty result',
    (tester) async {
      await openExplorer(tester);
      await tester.enterText(
        find.byKey(const ValueKey('explore-search-field')),
        '  BUSINESS  ',
      );
      await tester.pumpAndSettle();
      expect(find.text('1 lomba'), findsOneWidget);
      expect(find.text('Business Case Challenge'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('explore-filter-Hackathon')));
      await tester.pumpAndSettle();
      expect(find.text('0 lomba'), findsOneWidget);
      expect(find.text('Belum ada lomba yang cocok.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('explore-clear')));
      await tester.pumpAndSettle();
      expect(find.text('Innovation Hackathon'), findsOneWidget);
      expect(find.text('1 lomba'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('explore-search-field')),
        'not-a-competition',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tampilkan semua lomba'));
      await tester.pumpAndSettle();
      expect(find.text('3 lomba'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('explore-search-field')),
            )
            .controller!
            .text,
        isEmpty,
      );
    },
  );
  testWidgets(
    'Detail Back preserves typed query and list offset; detail Lomba returns to the same explorer',
    (tester) async {
      await openExplorer(tester);
      final field = find.byKey(const ValueKey('explore-search-field'));
      await tester.enterText(field, 'h');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('explore-detail-Research')),
      );
      await tester.pumpAndSettle();
      final controller = tester
          .widget<SingleChildScrollView>(
            find.byKey(const ValueKey('explore-scroll')),
          )
          .controller!;
      final before = controller.offset;
      expect(before, greaterThan(0));
      await tester.tap(find.byKey(const ValueKey('explore-detail-Research')));
      await tester.pumpAndSettle();
      expect(find.byType(CompetitionDetailPage), findsOneWidget);
      expect(find.text('2–3 anggota'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(controller.offset, before);
      expect(tester.widget<TextField>(field).controller!.text, 'h');
      await tester.tap(find.byKey(const ValueKey('explore-detail-Research')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Lomba')));
      await tester.pumpAndSettle();
      expect(find.byType(CompetitionExplorePage), findsOneWidget);
      expect(find.byType(CompetitionDetailPage), findsNothing);
      expect(controller.offset, before);
    },
  );
  testWidgets(
    'Nested detail Profil unwinds explorer before opening the actual profile destination',
    (tester) async {
      var opens = 0;
      await openHome(tester, onProfile: () => opens++);
      await tester.tap(find.byKey(const ValueKey('nav-Lomba')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('explore-detail-Business')),
      );
      await tester.tap(find.byKey(const ValueKey('explore-detail-Business')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Profil')));
      await tester.pumpAndSettle();
      expect(opens, 1);
      expect(find.byType(CompetitionExplorePage), findsNothing);
      expect(find.byType(CompetitionDetailPage), findsNothing);
    },
  );
  testWidgets(
    'Small screen, open keyboard and large text keep search and results usable',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 700),
              textScaler: TextScaler.linear(1.6),
              viewInsets: EdgeInsets.only(bottom: 260),
            ),
            child: const CompetitionExplorePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('explore-search-field')),
        'business',
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('explore-scroll')),
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('explore-detail-Business')).hitTestable(),
        findsOneWidget,
      );
    },
  );
}
