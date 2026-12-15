import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/faculty_availability_page.dart';
import 'package:temutim/widgets/lecturer_date_range.dart';
import 'package:temutim/widgets/faculty_readiness_review.dart';

import 'faculty_availability_test.dart' show MemoryDirectory;
import 'profile_test.dart' show profileUser;
import 'student_home_test.dart' show completeProfile;
import 'student_directory_test.dart' show ready;

void main() {
  testWidgets('Render readiness with the existing TemuTim design system', (
    t,
  ) async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    const frame = ValueKey('faculty-readiness-preview');
    Future<void> render(
      MemoryDirectory repository, {
      double textScale = 1,
    }) async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpWidget(
        RepaintBoundary(
          key: frame,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: FacultyAvailabilityPage(
              user: profileUser,
              profile: completeProfile,
              repository: repository,
            ),
          ),
        ),
      );
      await t.runAsync(() async {
        for (final asset in [
          'detail-back',
          'settings-keyround',
          'needs-calendardays',
          'needs-arrowleft',
          'lecturer-bookopen',
          'lecturer-clock',
          'lecturer-users',
        ]) {
          await precacheImage(
            AssetImage('assets/temutim/$asset.png'),
            t.element(find.byType(FacultyAvailabilityPage)),
          );
        }
      });
      await t.pumpAndSettle();
    }

    await render(MemoryDirectory());
    await expectLater(
      find.byKey(frame),
      matchesGoldenFile('previews/faculty-readiness-off.png'),
    );
    final repository = MemoryDirectory()..value = ready();
    await render(repository);
    await expectLater(
      find.byKey(frame),
      matchesGoldenFile('previews/faculty-readiness-on.png'),
    );
    await t.scrollUntilVisible(
      find.byType(LecturerDateRange),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    final now = DateTime.now();
    await t.ensureVisible(
      find.byKey(ValueKey('need-month-${now.year}-${now.month}')),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byKey(frame),
      matchesGoldenFile('previews/faculty-readiness-calendar.png'),
    );
    await t.scrollUntilVisible(
      find.text('Waktu luang per minggu'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byKey(frame),
      matchesGoldenFile('previews/faculty-readiness-fields.png'),
    );
    expect(t.takeException(), isNull);
    await t.tap(find.text('Simpan kesiapan'));
    await t.pumpAndSettle();
    await expectLater(
      find.byKey(frame),
      matchesGoldenFile('previews/faculty-readiness-review.png'),
    );
    final review = find.byType(FacultyReadinessReview);
    await t.ensureVisible(
      find.descendant(
        of: review,
        matching: find.text('NIM, email, dan file portofolio tidak dibagikan.'),
      ),
    );
    await t.pumpAndSettle();
    await expectLater(
      find.byKey(frame),
      matchesGoldenFile('previews/faculty-readiness-review-details.png'),
    );
    await t.tap(find.text('Batal'));
    await t.pumpAndSettle();
    expect(repository.writes, 0);
    expect(find.byType(FacultyAvailabilityPage), findsOneWidget);
    t.view.physicalSize = const Size(320, 568);
    await render(repository, textScale: 1.6);
    await t.tap(find.text('Simpan kesiapan'));
    await t.pumpAndSettle();
    expect(find.text('Batal').hitTestable(), findsOneWidget);
    expect(find.text('Izinkan').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.text('Batal'));
    await t.pumpAndSettle();
    expect(repository.writes, 0);
  });
}
