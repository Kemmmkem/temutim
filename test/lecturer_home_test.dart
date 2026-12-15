import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/lecturer_home_page.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/models/lecturer_activity.dart';

import 'lecturer_activity_test.dart' show MemoryActivities, sampleActivity;

import 'lecturer_entry_test.dart' show lecturerUser;

Future<void> openHome(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  AccountUser user = lecturerUser,
  MemoryActivities? repository,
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
      home: RepaintBoundary(
        key: const ValueKey('lecturer-golden'),
        child: LecturerHomePage(
          preview: true,
          user: user,
          repository:
              repository ??
              (MemoryActivities()
                ..items[user.uid] = [
                  sampleActivity(id: 'scientific'),
                  LecturerActivity(
                    id: 'community',
                    kind: ActivityKind.community,
                    title: 'Pendampingan literasi digital masyarakat',
                    description: 'Kegiatan masyarakat.',
                    studentCount: 3,
                    startDate: DateTime.utc(2026, 11, 2),
                    hoursPerWeek: 3,
                    workMode: 'Hybrid',
                  ),
                ]),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  testWidgets(
    'Filters change persisted activity context and preserve aggregate counts',
    (t) async {
      await openHome(t);
      expect(find.text('2 kegiatan'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      await tapKey(t, 'lecturer-filter-Pengabdian');
      expect(find.text('1 kegiatan'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('lecturer-activity-scientific')),
        findsNothing,
      );
      await tapKey(t, 'lecturer-activity-community');
      expect(find.text('Detail kegiatan'), findsOneWidget);
      expect(find.text('Kebutuhan mahasiswa'), findsOneWidget);
      expect(find.text('Media edukasi'), findsWidgets);
      expect(
        find.byKey(const ValueKey('lecturer-activity-nav-Kegiatan')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('lecturer-activity-nav-Beranda')),
        findsOneWidget,
      );
      await tapKey(t, 'lecturer-activity-detail-back');
      await t.pumpAndSettle();
      expect(find.byType(LecturerHomePage), findsOneWidget);
      expect(find.text('1 kegiatan'), findsOneWidget);
      await tapKey(t, 'lecturer-filter-Karya ilmiah');
      await tapKey(t, 'lecturer-activity-scientific');
      expect(find.text('Kebutuhan mahasiswa'), findsOneWidget);
      await tapKey(t, 'lecturer-activity-detail-back');
      await t.pumpAndSettle();
      await tapKey(t, 'lecturer-filter-Semua');
      expect(find.text('2 kegiatan'), findsOneWidget);
    },
  );
  testWidgets('Home omits the collaboration explanation card', (t) async {
    await openHome(t);

    expect(find.text('Kebutuhan jelas, kolaborasi terarah.'), findsNothing);
    expect(
      find.textContaining('TemuTim membantu menemukan mahasiswa'),
      findsNothing,
    );
  });
  testWidgets('Lecturer navigation omits the duplicate Kegiatan tab', (
    t,
  ) async {
    await openHome(t);

    expect(find.byKey(const ValueKey('lecturer-nav-Kegiatan')), findsNothing);
    expect(find.byKey(const ValueKey('lecturer-nav-Beranda')), findsOneWidget);
    expect(find.byKey(const ValueKey('lecturer-nav-Undangan')), findsOneWidget);
    expect(find.byKey(const ValueKey('lecturer-nav-Profil')), findsOneWidget);
  });
  testWidgets('Activity choice is retained on reopen; dismissing never saves', (
    t,
  ) async {
    await openHome(t);
    await t.tap(find.text('Buat kebutuhan'));
    await t.pumpAndSettle();
    await tapKey(t, 'lecturer-choice-community');
    expect(find.text('Pengabdian dipilih'), findsOneWidget);
    expect(
      find.text('Lengkapi detail kegiatan pada langkah berikutnya.'),
      findsOneWidget,
    );
    await t.tap(find.byTooltip('Tutup'));
    await t.pumpAndSettle();
    expect(find.text('2 kegiatan'), findsOneWidget);
    await t.tap(find.text('Buat kebutuhan'));
    await t.pumpAndSettle();
    expect(find.text('Pengabdian dipilih'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tapKey(t, 'lecturer-nav-Undangan');
    expect(find.text('Belum ada undangan terkirim'), findsOneWidget);
    await t.tap(find.byTooltip('Tutup'));
    await t.pumpAndSettle();
    await tapKey(t, 'lecturer-nav-Profil');
    expect(find.text('Pengaturan akun'), findsOneWidget);
    expect(find.text('Pak Raka'), findsOneWidget);
    expect(find.text('raka@upi.edu'), findsOneWidget);
    expect(find.text('Notifikasi'), findsNothing);
    await t.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await t.pumpAndSettle();
    expect(find.text('2 kegiatan'), findsOneWidget);
  });
  testWidgets('Student and unverified lecturer cannot enter lecturer Home', (
    t,
  ) async {
    for (final user in [
      const AccountUser(
        uid: 'student',
        email: 'student@upi.edu',
        name: 'Student',
        emailVerified: true,
        isLecturer: false,
      ),
      const AccountUser(
        uid: 'pending',
        email: 'pending@upi.edu',
        name: 'Pending',
        emailVerified: false,
        isLecturer: true,
      ),
    ]) {
      await openHome(t, user: user);
      expect(
        find.text('Halaman ini memerlukan akun dosen terverifikasi.'),
        findsOneWidget,
      );
      expect(find.text('Buat kebutuhan'), findsNothing);
    }
  });
  testWidgets(
    'Small screen large type keeps navigation and all sheets usable',
    (t) async {
      await openHome(t, size: const Size(320, 568), textScale: 1.8);
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('lecturer-nav-Kegiatan')), findsNothing);
      expect(t.takeException(), isNull);
      await tapKey(t, 'lecturer-filter-Pengabdian');
      await tapKey(t, 'lecturer-activity-community');
      expect(t.takeException(), isNull);
      await t.ensureVisible(
        find.byKey(const ValueKey('lecturer-activity-detail-back')),
      );
      await t.tap(find.byKey(const ValueKey('lecturer-activity-detail-back')));
      await t.pumpAndSettle();
      await tapKey(t, 'lecturer-nav-Beranda');
      await t.ensureVisible(find.text('Buat kebutuhan'));
      await t.tap(find.text('Buat kebutuhan'));
      await t.pumpAndSettle();
      await tapKey(t, 'lecturer-choice-scientific');
      expect(t.takeException(), isNull);
      await t.ensureVisible(find.byTooltip('Tutup'));
      await t.tap(find.byTooltip('Tutup'));
      await t.pumpAndSettle();
      await tapKey(t, 'lecturer-nav-Profil');
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('Lecturer Home and activity choice match reviewed preview', (
    t,
  ) async {
    await openHome(t);
    await t.runAsync(() async {
      final context = t.element(find.byType(LecturerHomePage));
      await Future.wait([
        for (final name in [
          'brand-mark',
          'robot',
          ...[
            'house',
            'bookopen',
            'mail',
            'userround',
            'arrowright',
            'x',
            'check',
            'users',
            'handheart',
            'clock',
          ].map((x) => 'lecturer-$x'),
        ])
          precacheImage(AssetImage('assets/temutim/$name.png'), context),
      ]);
    });
    await t.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('lecturer-golden')),
      matchesGoldenFile('previews/lecturer-home.png'),
    );
    await t.tap(find.text('Buat kebutuhan'));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-choice.png'),
    );
  });
}
