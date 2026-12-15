import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_candidate_preview.dart';
import 'package:temutim/models/lecturer_portfolio_preview.dart';
import 'package:temutim/screens/lecturer_candidate_detail_page.dart';
import 'package:temutim/screens/lecturer_recommendations_page.dart';

import 'lecturer_needs_flow_test.dart' as form;
import 'lecturer_recommendations_test.dart' as rec;

Future<void> detail(
  WidgetTester t,
  String id, {
  double scale = 1,
  Size size = const Size(390, 844),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Manrope'),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: LecturerCandidateDetailPage(
        candidate: lecturerCandidateExamples.firstWhere((p) => p.id == id),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  test(
    'Every eligible fictional profile owns two distinct portfolio previews',
    () {
      final profiles = lecturerCandidateExamples.where(
        (p) =>
            p.active && p.university == 'UPI' && (p.scientific || p.community),
      );
      expect(profiles.length, 10);
      for (final p in profiles) {
        final files = lecturerPortfolioExamples[p.id]!;
        expect(files.length, 2);
        expect(files.map((f) => f.filename).toSet().length, 2);
        expect(
          files.every(
            (f) =>
                f.title.isNotEmpty &&
                f.summary.isNotEmpty &&
                f.contributions.length == 3,
          ),
          true,
        );
        expect(lecturerCandidateAbout[p.id], isNotEmpty);
      }
      expect(
        lecturerPortfolioExamples['nadia']!.first.filename,
        'Ringkasan_Literatur.pdf',
      );
      expect(
        lecturerPortfolioExamples['maya']!.last.filename,
        'Materi_Edukasi.pdf',
      );
    },
  );
  testWidgets(
    'Tinjau opens full selected profile; back restores recommendation filter and offset',
    (t) async {
      await rec.open(t, rec.brief());
      await form.hit(t, 'lecturer-filter-writing');
      await form.hit(t, 'lecturer-candidate-lina');
      expect(find.byType(LecturerCandidateDetailPage), findsOneWidget);
      expect(find.text('Lina Ramadhani'), findsOneWidget);
      expect(find.text('Skill & kompetensi'), findsOneWidget);
      await t.tap(find.byTooltip('Kembali ke rekomendasi'));
      await t.pumpAndSettle();
      expect(find.byType(LecturerCandidateDetailPage), findsNothing);
      expect(
        t
            .widget<Semantics>(
              find.byKey(const ValueKey('lecturer-filter-writing')),
            )
            .properties
            .selected,
        true,
      );
      expect(
        find.byKey(const ValueKey('lecturer-candidate-lina')).hitTestable(),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'Portfolio jump, both previews and repeated close retain profile scroll',
    (t) async {
      await detail(t, 'nadia');
      await form.hit(t, 'lecturer-see-portfolio');
      expect(
        find.byKey(const ValueKey('lecturer-portfolio-0')).hitTestable(),
        findsOneWidget,
      );
      for (final i in [0, 1]) {
        await form.hit(t, 'lecturer-portfolio-$i');
        expect(find.text('Portofolio mahasiswa'), findsOneWidget);
        expect(
          find.text('Pratinjau contoh · bukan file asli.'),
          findsOneWidget,
        );
        expect(
          find.text(
            i == 0 ? 'Pemetaan sumber dan topik' : 'Struktur pembahasan',
          ),
          findsOneWidget,
        );
        final close = find.byTooltip('Tutup portofolio');
        await t.tap(close);
        await t.tap(close, warnIfMissed: false);
        await t.pumpAndSettle();
        expect(find.text('Portofolio mahasiswa'), findsNothing);
        expect(find.byType(LecturerCandidateDetailPage), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'Dual activity availability and small-screen large text stay readable',
    (t) async {
      await detail(t, 'maya', size: const Size(320, 568), scale: 1.8);
      await form.hit(t, 'lecturer-see-portfolio');
      await form.hit(t, 'lecturer-portfolio-1');
      await t.ensureVisible(find.text('Kembali ke profil'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kembali ke profil'));
      await t.pumpAndSettle();
      final scroll = find.byKey(const ValueKey('lecturer-candidate-scroll'));
      await t.drag(scroll, const Offset(0, 1500));
      await t.pumpAndSettle();
      await t.drag(scroll, const Offset(0, -600));
      await t.pumpAndSettle();
      expect(find.text('Karya ilmiah'), findsOneWidget);
      expect(find.text('Pengabdian'), findsOneWidget);
      expect(find.text('6 jam tersedia per minggu'), findsOneWidget);
      expect(find.text('4 jam tersedia per minggu'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('Faculty tab from detail returns through recommendation route', (
    t,
  ) async {
    String? result;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final value = await Navigator.of(c)
                    .push<LecturerRecommendationDestination>(
                      MaterialPageRoute(
                        builder: (_) =>
                            LecturerRecommendationsPage(activity: rec.brief()),
                      ),
                    );
                result = value?.name;
              },
              child: const Text('Open recommendations'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open recommendations'));
    await t.pumpAndSettle();
    await form.hit(t, 'lecturer-candidate-nadia');
    await form.hit(t, 'lecturer-nav-Undangan');
    expect(result, 'invitations');
    expect(find.text('Open recommendations'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Detail and portfolio match Figma visual reference', (t) async {
    await detail(t, 'nadia');
    await t.runAsync(() async {
      final c = t.element(find.byType(LecturerCandidateDetailPage));
      await Future.wait([
        for (final asset in [
          'robot',
          'needs-arrowleft',
          'lecturer-check',
          'lecturer-bookopen',
          'lecturer-house',
          'lecturer-mail',
          'lecturer-userround',
          'candidate-file',
          'settings-chevronright',
        ])
          precacheImage(AssetImage('assets/temutim/$asset.png'), c),
      ]);
    });
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-candidate-detail.png'),
    );
    await form.hit(t, 'lecturer-see-portfolio');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-candidate-portfolio-section.png'),
    );
    await form.hit(t, 'lecturer-portfolio-0');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-candidate-portfolio-preview.png'),
    );
  });
}
