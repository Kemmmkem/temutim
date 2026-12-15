import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/widgets/lecturer_date_range.dart';

void main() {
  testWidgets(
    'Calendar includes leap day, disables past days and moves months',
    (t) async {
      DateTime? chosen;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LecturerDateRange(
                today: DateTime.utc(2028, 2, 15),
                initialMonth: DateTime.utc(2028, 2),
                start: null,
                end: null,
                onSelected: (d) => chosen = d,
                scale: 1,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('need-day-2028-2-29')), findsOneWidget);
      expect(
        t
            .widget<InkWell>(find.byKey(const ValueKey('need-day-2028-2-14')))
            .onTap,
        isNull,
      );
      expect(
        t
            .widget<IconButton>(
              find.byKey(const ValueKey('need-month-previous')),
            )
            .onPressed,
        isNull,
      );
      await t.tap(find.byKey(const ValueKey('need-day-2028-2-29')));
      expect(chosen, DateTime.utc(2028, 2, 29));
      await t.tap(find.byKey(const ValueKey('need-month-next')));
      await t.pumpAndSettle();
      expect(find.text('Maret 2028'), findsOneWidget);
      expect(find.text('April 2028'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('need-month-previous')));
      await t.pumpAndSettle();
      expect(find.text('Februari 2028'), findsOneWidget);
    },
  );
  testWidgets(
    'Consecutive months cross years and keep explicit endpoint semantics',
    (t) async {
      final taskSemantics = t.ensureSemantics();

      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LecturerDateRange(
                today: DateTime.utc(2026, 10, 17),
                initialMonth: DateTime.utc(2026, 12),
                start: DateTime.utc(2026, 12, 31),
                end: DateTime.utc(2027, 1, 4),
                onSelected: (_) {},
                scale: 1,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Desember 2026'), findsOneWidget);
      expect(find.text('Januari 2027'), findsOneWidget);
      expect(
        find.bySemanticsLabel('31 Des 2026, tanggal mulai'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('4 Jan 2027, tanggal selesai'),
        findsOneWidget,
      );
      expect(find.text('31 Des 2026 – 4 Jan 2027'), findsOneWidget);
      taskSemantics.dispose();
    },
  );
}
