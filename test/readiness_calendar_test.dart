import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/faculty_availability_page.dart';
import 'package:temutim/widgets/lecturer_date_range.dart';

import 'faculty_availability_test.dart' show MemoryDirectory;
import 'profile_test.dart' show profileUser;
import 'student_home_test.dart' show completeProfile;
import 'student_directory_test.dart' show ready;

void main() {
  testWidgets('Shared calendar changes months with left and right swipes', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LecturerDateRange(
              today: DateTime.utc(2026, 11, 1),
              initialMonth: DateTime.utc(2026, 11),
              start: null,
              end: null,
              scale: 1,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    final november = find.byKey(const ValueKey('need-month-2026-11'));
    await t.drag(november, const Offset(-240, 0));
    await t.pumpAndSettle();
    expect(november, findsNothing);
    expect(find.text('Januari 2027'), findsOneWidget);
    await t.drag(
      find.byKey(const ValueKey('need-month-2026-12')),
      const Offset(240, 0),
    );
    await t.pumpAndSettle();
    expect(november, findsOneWidget);
    expect(find.text('Januari 2027'), findsNothing);
  });

  testWidgets(
    'Student readiness uses the shared calendar and keeps selected range',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final repository = MemoryDirectory()..value = ready();
      await t.pumpWidget(
        MaterialApp(
          home: FacultyAvailabilityPage(
            user: profileUser,
            profile: completeProfile,
            repository: repository,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.byType(LecturerDateRange), 250);
      expect(find.byType(LecturerDateRange), findsOneWidget);
      final now = DateTime.now();
      final next = DateTime.utc(now.year, now.month + 1);
      final firstMonth = find.byKey(
        ValueKey('need-month-${now.year}-${now.month}'),
      );
      await t.ensureVisible(firstMonth);
      await t.pumpAndSettle();
      await t.drag(firstMonth, const Offset(-240, 0));
      await t.pumpAndSettle();
      expect(firstMonth, findsNothing);
      final start = find.byKey(
        ValueKey('need-day-${next.year}-${next.month}-2'),
      );
      await t.ensureVisible(start);
      await t.pumpAndSettle();
      await t.tap(start);
      await t.pumpAndSettle();
      final nextCalendar = find.byKey(
        ValueKey('need-month-${next.year}-${next.month}'),
      );
      await t.ensureVisible(nextCalendar);
      await t.pumpAndSettle();
      await t.drag(nextCalendar, const Offset(-240, 0));
      await t.pumpAndSettle();
      final last = DateTime.utc(now.year, now.month + 2);
      final end = find.byKey(
        ValueKey('need-day-${last.year}-${last.month}-12'),
      );
      await t.ensureVisible(end);
      await t.pumpAndSettle();
      await t.tap(end);
      await t.pumpAndSettle();
      final calendar = t.widget<LecturerDateRange>(
        find.byType(LecturerDateRange),
      );
      expect(calendar.start, DateTime.utc(next.year, next.month, 2));
      expect(calendar.end, DateTime.utc(last.year, last.month, 12));
      expect(repository.writes, 0);
      expect(find.byType(DateRangePickerDialog), findsNothing);
      await t.tap(find.text('Simpan kesiapan'));
      await t.pumpAndSettle();
      await t.tap(find.text('Izinkan'));
      await t.pumpAndSettle();
      expect(repository.writes, 1);
      expect(repository.value!.startDate, calendar.start);
      expect(repository.value!.endDate, calendar.end);
    },
  );
}
