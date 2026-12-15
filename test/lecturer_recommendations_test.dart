import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_activity.dart';
import 'package:temutim/models/lecturer_candidate_preview.dart';
import 'package:temutim/screens/lecturer_recommendations_page.dart';
import 'package:temutim/services/lecturer_activities.dart';

import 'lecturer_activity_test.dart' show MemoryActivities;
import 'lecturer_entry_test.dart' show lecturerUser;
import 'lecturer_needs_flow_test.dart' as form;

LecturerActivity brief({
  ActivityKind kind = ActivityKind.scientific,
  int hours = 4,
  DateTime? end,
  List<ActivityRole>? roles,
}) => LecturerActivity(
  id: 'reviewed',
  kind: kind,
  title: kind == ActivityKind.scientific
      ? 'Kajian literatur pembelajaran digital'
      : 'Pendampingan literasi digital masyarakat',
  description: 'Kolaborasi mahasiswa.',
  studentCount: 7,
  startDate: DateTime.utc(2026, 11, 2),
  endDate: end ?? DateTime.utc(2026, 12, 14),
  hoursPerWeek: hours,
  workMode: 'Hybrid',
  roleGroups:
      roles ??
      const [
        ActivityRole.custom(
          id: 'literature',
          title: 'Riset literatur',
          quantity: 3,
          skillIds: ['kajian-literatur', 'sitasi'],
        ),
        ActivityRole.custom(
          id: 'writing',
          title: 'Penulisan',
          quantity: 4,
          skillIds: ['penulisan'],
        ),
      ],
);
Future<void> open(
  WidgetTester t,
  LecturerActivity a, {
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
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: LecturerRecommendationsPage(activity: a),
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
  test('Preview candidates match custom skills, full period, hours, method and willingness', () {
    expect(lecturerCandidatesFor(brief()).map((p) => p.id), [
      'nadia',
      'lina',
      'maya',
    ]);
    expect(lecturerCandidatesFor(brief(hours: 11)), isEmpty);
    expect(
      lecturerCandidatesFor(brief(end: DateTime.utc(2027, 1, 1))),
      isEmpty,
    );
    expect(
      lecturerCandidatesFor(
        brief(
          roles: const [
            ActivityRole.custom(
              id: 'custom',
              title: 'Pengolah statistik',
              quantity: 7,
              skillIds: ['analisis-data'],
            ),
          ],
        ),
      ).map((p) => p.id),
      ['bima'],
    );
    expect(
      lecturerCandidatesFor(
        brief(
          kind: ActivityKind.community,
          hours: 5,
          end: DateTime.utc(2026, 11, 30),
          roles: const [
            ActivityRole.custom(
              id: 'media',
              title: 'Media edukasi',
              quantity: 3,
              skillIds: ['penyusunan-materi'],
            ),
            ActivityRole.custom(
              id: 'field',
              title: 'Tim lapangan',
              quantity: 4,
              skillIds: ['fotografi', 'pendampingan'],
            ),
          ],
        ),
      ).map((p) => p.id),
      ['salsa', 'rizky', 'gita'],
    );
  });
  testWidgets(
    'Review retains real brief, filters roles and closes profile without resetting filter',
    (t) async {
      await open(t, brief());
      expect(
        find.text('Kajian literatur pembelajaran digital'),
        findsOneWidget,
      );
      expect(
        find.text('7 mahasiswa · 4 jam / minggu · Hybrid'),
        findsOneWidget,
      );
      expect(
        find.text('Data mahasiswa contoh · bukan pengguna asli.'),
        findsOneWidget,
      );
      await form.hit(t, 'lecturer-filter-writing');
      expect(find.text('3 kandidat'), findsOneWidget);
      await form.hit(t, 'lecturer-candidate-lina');
      expect(find.text('Detail mahasiswa'), findsOneWidget);
      expect(find.text('Lina Ramadhani'), findsWidgets);
      await t.tap(find.byTooltip('Kembali ke rekomendasi'));
      await t.pumpAndSettle();
      expect(find.text('Detail mahasiswa'), findsNothing);
      expect(
        t
            .widget<Semantics>(
              find.byKey(const ValueKey('lecturer-filter-writing')),
            )
            .properties
            .selected,
        true,
      );
    },
  );
  testWidgets('No candidates and small-screen large-text layouts stay usable', (
    t,
  ) async {
    await open(t, brief(hours: 11), size: const Size(320, 568), scale: 1.8);
    expect(find.text('0 kandidat'), findsOneWidget);
    expect(find.text('Belum ada mahasiswa contoh yang sesuai'), findsOneWidget);
    expect(t.takeException(), isNull);
    await form.hit(t, 'lecturer-edit-brief');
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'Save waits for ACK then opens recommendations; editing keeps same form and ID',
    (t) async {
      final repo = MemoryActivities()..fail = true;
      final c = LecturerActivities(uid: lecturerUser.uid, repository: repo);
      addTearDown(c.dispose);
      await form.open(t, c);
      await form.time(t);
      await form.hit(t, 'need-next');
      await form.hit(t, 'need-save');
      expect(find.byType(LecturerRecommendationsPage), findsNothing);
      expect(find.text('Belum tersimpan. Coba lagi.'), findsOneWidget);
      repo.fail = false;
      await form.hit(t, 'need-save');
      expect(find.byType(LecturerRecommendationsPage), findsOneWidget);
      await form.hit(t, 'lecturer-edit-brief');
      expect(find.text('Waktu pelaksanaan'), findsOneWidget);
      expect(repo.ids, 1);
      await form.hit(t, 'need-step-0');
      expect(find.text('Kajian pembelajaran digital'), findsOneWidget);
      await form.hit(t, 'lecturer-nav-Beranda');
      expect(
        find.text(
          'Kebutuhan ini belum disimpan. Tetap di sini untuk melanjutkan isianmu.',
        ),
        findsNothing,
      );
      expect(
        find.text(
          'Perubahan sejak penyimpanan terakhir mungkin belum disimpan. Kegiatan yang sudah disimpan tetap ada.',
        ),
        findsOneWidget,
      );
      await t.tap(find.text('Lanjut mengisi'));
      await t.pumpAndSettle();
      expect(find.text('Kajian pembelajaran digital'), findsOneWidget);
    },
  );
  testWidgets('Lecturer recommendations Figma visual state', (t) async {
    await open(t, brief());
    await t.runAsync(() async {
      final context = t.element(find.byType(LecturerRecommendationsPage));
      await Future.wait([
        for (final asset in [
          'robot',
          'needs-arrowleft',
          'lecturer-bookopen',
          'lecturer-house',
          'lecturer-mail',
          'lecturer-userround',
          'lecturer-check',
          'lecturer-clock',
        ])
          precacheImage(AssetImage('assets/temutim/$asset.png'), context),
      ]);
    });
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-recommendations.png'),
    );
    await form.hit(t, 'lecturer-candidate-nadia');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-candidate-detail-with-invite.png'),
    );
  });
}

