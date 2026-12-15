import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/widgets/lecturer_date_range.dart';

void main() {
  testWidgets(
    'Second calendar can change months and retains selected range across years',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LecturerDateRange(
                today: DateTime.utc(2026, 10, 17),
                initialMonth: DateTime.utc(2026, 11),
                start: DateTime.utc(2026, 11, 2),
                end: DateTime.utc(2026, 12, 4),
                onSelected: (_) =>
                    fail('Month navigation must not select a date'),
                scale: 1,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final next = find.byKey(const ValueKey('need-month-next-secondary'));
      expect(next, findsOneWidget);
      await t.ensureVisible(next);
      await t.tap(next);
      await t.pumpAndSettle();
      expect(find.text('Desember 2026'), findsOneWidget);
      expect(find.text('Januari 2027'), findsOneWidget);
      expect(find.text('2 Nov – 4 Des 2026'), findsOneWidget);
      final previous = find.byKey(
        const ValueKey('need-month-previous-secondary'),
      );
      await t.ensureVisible(previous);
      await t.tap(previous);
      await t.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('Desember 2026'), findsOneWidget);
    },
  );
}
