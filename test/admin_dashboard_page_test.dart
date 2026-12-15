import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/admin/admin_dashboard_page.dart';
import 'package:temutim/admin/admin_ui.dart';
import 'package:temutim/models/admin_dashboard_metrics.dart';
import 'package:temutim/models/competition.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/competition_repository.dart';
import 'package:temutim/widgets/temutim_design_system.dart';

void main() {
  test('admin hero surfaces use the approved TemuTim warm gradient', () {
    expect(adminRedGradient, temutimWarmRedGradient);
  });

  testWidgets('shows operational dashboard sections from real metrics', (
    tester,
  ) async {
    await showDashboard(
      tester,
      metrics: snapshot(),
      competitions: [competition()],
    );

    expect(find.text('Dashboard kampus'), findsOneWidget);
    expect(
      find.text('Pantau kebutuhan kampus dan lanjutkan pekerjaan penting.'),
      findsOneWidget,
    );
    final dashboardHero = find.byKey(const ValueKey('admin-dashboard-hero'));
    expect(dashboardHero, findsOneWidget);
    final dashboardTitle = find.byKey(const ValueKey('admin-dashboard-title'));
    expect(dashboardTitle, findsOneWidget);
    final titleWidget = tester.widget<Text>(dashboardTitle);
    expect(titleWidget.style?.color, Colors.white);
    expect(titleWidget.style?.fontWeight, FontWeight.w700);
    expect(
      find.descendant(of: dashboardHero, matching: dashboardTitle),
      findsOneWidget,
    );
    final brandBar = find.byKey(const ValueKey('authenticated-header-admin'));
    expect(brandBar, findsOneWidget);
    expect(
      find.descendant(of: brandBar, matching: find.text('TemuTim')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: brandBar, matching: find.text('Admin')),
      findsOneWidget,
    );
    final brandLogo = tester
        .widgetList<Image>(
          find.descendant(of: brandBar, matching: find.byType(Image)),
        )
        .single;
    expect(
      (brandLogo.image as AssetImage).assetName,
      'assets/temutim/brand-mark.png',
    );
    expect(brandLogo.color, adminRed);
    final dashboardDecoration =
        tester.widget<Container>(dashboardHero).decoration! as BoxDecoration;
    expect(dashboardDecoration.gradient, adminRedGradient);
    expect(tester.getTopLeft(dashboardHero).dy, greaterThanOrEqualTo(32));
    expect(tester.getSize(dashboardHero).height, greaterThanOrEqualTo(136));
    expect(
      find.descendant(
        of: dashboardHero,
        matching: find.byKey(const ValueKey('admin-dashboard-mascot')),
      ),
      findsOneWidget,
    );

    expect(find.byKey(const ValueKey('admin-campus-summary')), findsOneWidget);
    final campusDecoration =
        tester
                .widget<Container>(
                  find.byKey(const ValueKey('admin-campus-summary')),
                )
                .decoration!
            as BoxDecoration;
    expect(campusDecoration.color, Colors.white);
    expect(campusDecoration.gradient, isNull);
    final compositionDecoration =
        tester
                .widget<Container>(
                  find.byKey(const ValueKey('admin-user-composition')),
                )
                .decoration!
            as BoxDecoration;
    expect(compositionDecoration.boxShadow, isNotEmpty);
    for (final label in ['Lomba aktif', 'Kebutuhan tim']) {
      final decoration =
          tester
                  .widget<Container>(find.byKey(ValueKey('admin-kpi-$label')))
                  .decoration!
              as BoxDecoration;
      expect(decoration.color, Colors.white);
      expect(decoration.boxShadow, isNotEmpty);
    }
    final competitionHero = find.byKey(
      const ValueKey('admin-competition-hero'),
    );
    expect(competitionHero, findsOneWidget);
    final competitionDecoration =
        tester.widget<Container>(competitionHero).decoration! as BoxDecoration;
    expect(competitionDecoration.color, Colors.white);
    expect(competitionDecoration.gradient, isNull);
    expect(competitionDecoration.boxShadow, isNotEmpty);
    expect(
      tester.getTopLeft(dashboardHero).dy,
      lessThan(tester.getTopLeft(competitionHero).dy),
    );
    expect(
      tester.getTopLeft(competitionHero).dy,
      lessThan(
        tester
            .getTopLeft(find.byKey(const ValueKey('admin-campus-summary')))
            .dy,
      ),
    );
    expect(
      find.byKey(const ValueKey('admin-user-composition')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-user-composition-chart')),
      findsOneWidget,
    );
    expect(find.text('16 total pengguna'), findsOneWidget);
    expect(find.text('12 Mahasiswa'), findsOneWidget);
    expect(find.text('4 Dosen'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('admin-campus-gradient-artwork')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: competitionHero,
        matching: find.byIcon(Icons.auto_awesome_rounded),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: competitionHero,
        matching: find.byIcon(Icons.emoji_events_rounded),
      ),
      findsNothing,
    );

    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();
    expect(find.text('Perlu perhatian'), findsNothing);
    expect(find.text('Kondisi kolaborasi'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -320));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('admin-skill-priorities')),
      findsOneWidget,
    );
    for (final skillId in ['backend', 'desain-grafis', 'desain-ui-ux']) {
      expect(find.byKey(ValueKey('admin-skill-bar-$skillId')), findsOneWidget);
      final barRow = tester.widget<Row>(
        find.byKey(ValueKey('admin-skill-bar-row-$skillId')),
      );
      expect(barRow.direction, Axis.horizontal);
    }
    for (final ratio in ['1/4', '0/3', '2/2']) {
      expect(find.text(ratio), findsNothing);
    }
    expect(find.text('6 mahasiswa'), findsOneWidget);
    expect(find.text('4 mahasiswa'), findsOneWidget);
    expect(find.text('2 mahasiswa'), findsOneWidget);
    expect(find.text('Skill mahasiswa tersedia'), findsOneWidget);
    final dashboardBars = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith(
            'admin-skill-bar-',
          ) &&
          !(widget.key! as ValueKey<String>).value.startsWith(
            'admin-skill-bar-row-',
          ),
    );
    expect(dashboardBars, findsNWidgets(5));
    final barGradients = <LinearGradient>[];
    for (final skillId in [
      'backend',
      'desain-grafis',
      'desain-ui-ux',
      'ai-ml',
      'analisis-bisnis',
    ]) {
      final decoration =
          tester
                  .widget<Container>(
                    find.byKey(ValueKey('admin-skill-bar-$skillId')),
                  )
                  .decoration!
              as BoxDecoration;
      barGradients.add(decoration.gradient! as LinearGradient);
    }
    expect(barGradients.first.colors, [
      temutimGradientCrimson,
      temutimGradientCoral,
    ]);
    expect(
      barGradients.skip(1).map((gradient) => gradient.colors),
      everyElement(const [Color(0xFFE3A62F), Color(0xFFF6C85F)]),
    );
    expect(
      find.byKey(const ValueKey('admin-skill-bar-statistika')),
      findsNothing,
    );
    expect(find.textContaining('siap ·'), findsNothing);
    expect(find.text('Perlu ditindaklanjuti'), findsNothing);
    expect(find.text('Aksi cepat'), findsNothing);
  });

  testWidgets('hides empty charts and stays usable on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await showDashboard(
      tester,
      metrics: null,
      competitions: const [],
      textScale: 1.3,
    );

    expect(find.text('Jadwal mulai lomba · 12 bulan terakhir'), findsNothing);
    expect(find.text('Kebutuhan skill tim dan mahasiswa siap'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -620));
    await tester.pumpAndSettle();
    expect(
      find.text('Belum ada aktivitas yang perlu ditindaklanjuti.'),
      findsNothing,
    );
    expect(find.text('Data perhatian belum lengkap.'), findsNothing);
    expect(find.text('Belum ada hal mendesak.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('removed action sections stay absent', (tester) async {
    await showDashboard(tester, metrics: snapshot(), competitions: const []);
    expect(find.text('Perlu ditindaklanjuti'), findsNothing);
    expect(find.text('Aksi cepat'), findsNothing);
    expect(find.text('Kelola kolaborasi'), findsNothing);
  });
}

Future<void> showDashboard(
  WidgetTester tester, {
  required AdminMetricsSnapshot? metrics,
  required List<Competition> competitions,
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: AdminDashboardPage(
          repository: MemoryCompetitionRepository(competitions),
          user: const AccountUser(
            uid: 'admin',
            email: 'admin@upi.edu',
            name: 'Admin',
            emailVerified: true,
            isLecturer: false,
            isAdmin: true,
          ),
          metricsSnapshot: metrics,
          metricsLoading: false,
          metricsError: null,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

AdminMetricsSnapshot snapshot() => AdminMetricsSnapshot(
  fromCache: false,
  metrics: AdminDashboardMetrics(
    updatedAt: DateTime.utc(2026, 11, 18),
    profiles: const AdminProfileMetrics(
      total: 12,
      complete: 8,
      byProgram: {},
      bySkill: {'backend': 6, 'desain-grafis': 4, 'desain-ui-ux': 2},
      byInterest: {},
    ),
    readiness: const AdminReadinessMetrics(
      active: 3,
      byActivityType: {},
      bySkill: {'backend': 1, 'desain-grafis': 0, 'desain-ui-ux': 2},
    ),
    collaboration: const AdminCollaborationMetrics(
      teamNeeds: 2,
      lecturerActivities: 1,
      lecturerRequestedPositions: 4,
      filledPositions: 2,
      uniqueStudents: 3,
      teamSkillDemand: {'backend': 4, 'desain-grafis': 3, 'desain-ui-ux': 2},
    ),
    lecturers: const AdminLecturerMetrics(
      total: 4,
      activityCount: 1,
      activitiesByType: {},
    ),
    invitations: const {'pending': 2},
    competitions: const AdminCompetitionMetrics(
      total: 1,
      byStatus: {'published': 1},
      byCategory: {'Business': 1},
    ),
  ),
);

Competition competition() => Competition(
  id: 'competition',
  title: 'Business plan competition',
  organizer: 'UPI',
  category: 'Business',
  level: 'Nasional',
  description: 'Kompetisi business plan mahasiswa.',
  registrationUrl: 'https://example.com/register',
  registrationDeadline: DateTime.now().add(const Duration(days: 2)),
  status: CompetitionStatus.published,
  creatorUid: 'admin',
  lastEditorUid: 'admin',
  revision: 1,
);

class MemoryCompetitionRepository implements CompetitionRepository {
  MemoryCompetitionRepository(this.items);
  final List<Competition> items;

  @override
  String newId() => 'new';

  @override
  Stream<List<Competition>> watchForAdmin() => Stream.value(items);

  @override
  Stream<List<Competition>> watchPublished({DateTime? now}) =>
      Stream.value(items);

  @override
  Future<String> uploadPoster({
    required String competitionId,
    required String fileName,
    required Uint8List bytes,
  }) async => 'poster';

  @override
  Future<void> deletePoster(String path) async {}

  @override
  Future<Competition> save(
    Competition value, {
    required int expectedRevision,
  }) async => value;
}
