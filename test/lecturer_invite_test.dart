import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_activity.dart';
import 'package:temutim/models/lecturer_candidate_preview.dart';
import 'package:temutim/models/lecturer_invitation_preview.dart';
import 'package:temutim/screens/lecturer_invite_page.dart';
import 'package:temutim/screens/lecturer_recommendations_page.dart';

import 'lecturer_recommendations_test.dart' as rec;
import 'lecturer_needs_flow_test.dart' as form;

final nadia = lecturerCandidateExamples.firstWhere((p) => p.id == 'nadia');
const message =
    'Selamat siang, saya ingin mengundang Anda untuk membantu kajian literatur. Apakah bersedia berdiskusi mengenai kontribusi dan jadwalnya?';
Future<void> openInvite(
  WidgetTester t,
  LecturerInvitationPreviewSession session, {
  LecturerActivity? activity,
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
      home: LecturerInvitePage(
        activity: activity ?? rec.brief(),
        candidate: nadia,
        session: session,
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
  test('Session isolates activity-recipient pairs, validates roles and blocks duplicate simulations', () {
    final s = LecturerInvitationPreviewSession();
    addTearDown(s.dispose);
    final a = rec.brief();
    expect(s.send(a, nadia, 'unknown', message), false);
    expect(s.send(a, nadia, 'literature', '   '), false);
    expect(s.send(rec.brief(hours: 11), nadia, 'literature', message), false);
    expect(s.send(a, nadia, 'literature', message), true);
    expect(s.send(a, nadia, 'writing', 'Replacement'), false);
    expect(s.pendingFor(a.id, nadia.id)!.message, message);
    final another = LecturerActivity(
      id: 'another',
      kind: a.kind,
      title: 'Kegiatan lainnya',
      description: a.description,
      studentCount: a.studentCount,
      startDate: a.startDate,
      endDate: a.endDate,
      hoursPerWeek: a.hoursPerWeek,
      workMode: a.workMode,
      roleGroups: a.roles,
    );
    expect(s.send(another, nadia, 'writing', 'Pesan kegiatan lain.'), true);
    expect(s.pendingFor(a.id, nadia.id)!.activity.title, a.title);
    expect(s.pendingFor(another.id, nadia.id)!.role.title, 'Penulisan');
    expect(s.sent.length, 2);
    s.dispose();
    expect(s.sent, isEmpty);
    expect(s.send(a, nadia, 'literature', message), false);
  });
  testWidgets(
    'Empty validation, custom message, role and cancel confirmation preserve form',
    (t) async {
      final s = LecturerInvitationPreviewSession();
      addTearDown(s.dispose);
      await openInvite(t, s);
      expect(find.text('7 mahasiswa dibutuhkan'), findsOneWidget);
      await form.hit(t, 'lecturer-review-invite');
      expect(
        find.text('Isi pesan terlebih dahulu sebelum melanjutkan.'),
        findsOneWidget,
      );
      await form.hit(t, 'lecturer-offer-writing');
      await t.enterText(
        find.byKey(const ValueKey('lecturer-invite-message')),
        message,
      );
      t.testTextInput.hide();
      await t.pumpAndSettle();
      await form.hit(t, 'lecturer-review-invite');
      expect(find.text('Konfirmasi undangan'), findsOneWidget);
      expect(find.descendant(of:find.byType(BottomSheet),matching:find.text(message)), findsOneWidget);
      expect(s.sent, isEmpty);
      await t.tap(find.byTooltip('Tutup konfirmasi undangan'));
      await t.pumpAndSettle();
      expect(
        t
            .widget<TextField>(
              find.byKey(const ValueKey('lecturer-invite-message')),
            )
            .controller!
            .text,
        message,
      );
      expect(
        t
            .widget<Semantics>(
              find.byKey(const ValueKey('lecturer-offer-writing')),
            )
            .properties
            .selected,
        true,
      );
      expect(s.sent, isEmpty);
    },
  );
  testWidgets(
    'Only explicit confirm records one pending simulation and repeated taps are safe',
    (t) async {
      final s = LecturerInvitationPreviewSession();
      addTearDown(s.dispose);
      await openInvite(t, s);
      await t.enterText(
        find.byKey(const ValueKey('lecturer-invite-message')),
        message,
      );
      t.testTextInput.hide();
      await t.pumpAndSettle();
      await form.hit(t, 'lecturer-review-invite');
      final confirm = find.byKey(const ValueKey('lecturer-confirm-invite'));
      await t.ensureVisible(confirm);
      await t.pumpAndSettle();
      await t.tap(confirm);
      await t.tap(confirm, warnIfMissed: false);
      await t.pumpAndSettle();
      expect(find.text('Status undangan'), findsOneWidget);
      expect(find.text('Menunggu jawaban · simulasi'), findsOneWidget);
      expect(s.sent.length, 1);
      await openInvite(t, s);
      expect(find.text('Status undangan'), findsOneWidget);
      expect(s.sent.length, 1);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'Full recommendation-profile-invite route returns to same student and avoids duplicates',
    (t) async {
      final s = LecturerInvitationPreviewSession();
      addTearDown(s.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: LecturerRecommendationsPage(
            activity: rec.brief(),
            invitationSession: s,
          ),
        ),
      );
      await t.pumpAndSettle();
      await form.hit(t, 'lecturer-candidate-nadia');
      await form.hit(t, 'lecturer-invite-student');
      await t.enterText(
        find.byKey(const ValueKey('lecturer-invite-message')),
        message,
      );
      t.testTextInput.hide();
      await t.pumpAndSettle();
      await form.hit(t, 'lecturer-review-invite');
      await form.hit(t, 'lecturer-confirm-invite');
      await form.hit(t, 'lecturer-return-profile');
      expect(find.text('Detail mahasiswa'), findsOneWidget);
      expect(find.text('Nadia Putri'), findsOneWidget);
      await form.hit(t, 'lecturer-invite-student');
      expect(find.text('Status undangan'), findsOneWidget);
      expect(s.sent.length, 1);
    },
  );
  testWidgets(
    'Incompatible brief cannot invite and large text with keyboard stays usable',
    (t) async {
      final s = LecturerInvitationPreviewSession();
      addTearDown(s.dispose);
      await openInvite(t, s, activity: rec.brief(hours: 11));
      expect(find.text('Kebutuhan belum sesuai'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('lecturer-review-invite')),
        findsNothing,
      );
      await openInvite(t, s, size: const Size(320, 568), scale: 1.8);
      await t.enterText(
        find.byKey(const ValueKey('lecturer-invite-message')),
        message,
      );
      t.view.viewInsets = const FakeViewPadding(bottom: 200);
      addTearDown(t.view.resetViewInsets);
      await t.pumpAndSettle();
      await form.hit(t, 'lecturer-review-invite');
      await form.hit(t, 'lecturer-confirm-invite');
      expect(find.text('Status undangan'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('Invitation form, confirmation and status match Figma', (
    t,
  ) async {
    final s = LecturerInvitationPreviewSession();
    addTearDown(s.dispose);
    await openInvite(t, s);
    await t.runAsync(() async {
      final c = t.element(find.byType(LecturerInvitePage));
      await Future.wait([
        for (final asset in [
          'robot',
          'needs-arrowleft',
          'lecturer-house',
          'lecturer-bookopen',
          'lecturer-mail',
          'lecturer-userround',
        ])
          precacheImage(AssetImage('assets/temutim/$asset.png'), c),
      ]);
    });
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-invite-form.png'),
    );
    await t.enterText(
      find.byKey(const ValueKey('lecturer-invite-message')),
      message,
    );
    t.testTextInput.hide();
    await t.pumpAndSettle();
    await form.hit(t, 'lecturer-review-invite');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-invite-confirm.png'),
    );
    await form.hit(t, 'lecturer-confirm-invite');
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('previews/lecturer-invite-status.png'),
    );
  });
}
