import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_activity.dart';

LecturerActivity scheduled({
  ActivityKind kind = ActivityKind.scientific,
  int hours = 11,
  DateTime? start,
  DateTime? end,
}) => LecturerActivity(
  id: 'scheduled',
  kind: kind,
  title: 'Kolaborasi mahasiswa',
  description: 'Pendampingan dan analisis.',
  studentCount: 7,
  startDate: start ?? DateTime.utc(2026, 11, 2),
  endDate: end ?? DateTime.utc(2026, 12, 18),
  hoursPerWeek: hours,
  workMode: 'Hybrid',
  roleGroups: const [
    ActivityRole.custom(
      id: 'role-1',
      title: 'Pendamping',
      quantity: 7,
      skillIds: ['komunikasi'],
    ),
  ],
);

void main() {
  test('Both activity kinds persist explicit dates and hours in schema3', () {
    for (final kind in ActivityKind.values) {
      final a = scheduled(kind: kind);
      expect(a.isValid, true);
      expect(a.endDate, DateTime.utc(2026, 12, 18));
      expect(a.content['schemaVersion'], 3);
      expect(a.content['hoursPerWeek'], 11);
      expect(a.content['endDate'], DateTime.utc(2026, 12, 18));
      expect(a.period, '2 Nov – 18 Des 2026');
    }
  });
  test('Schedule rejects backwards dates and hours outside a week; allows a single day', () {
    expect(scheduled(end: DateTime.utc(2026, 11, 1)).isValid, false);
    expect(scheduled(hours: 0).isValid, false);
    expect(scheduled(hours: 169).isValid, false);
    expect(scheduled(hours: 1, end: DateTime.utc(2026, 11, 2)).isValid, true);
    expect(scheduled(hours: 168, end: DateTime.utc(2101)).isValid, false);
  });
}
