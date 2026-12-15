import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_activity.dart';
import 'package:temutim/services/lecturer_activity_repository.dart';

import 'lecturer_activity_test.dart' show sampleActivity;
import 'lecturer_schedule_model_test.dart' show scheduled;

Map<String, dynamic> persisted(LecturerActivity a) => {
  ...a.content.map(
    (k, v) => MapEntry(k, v is DateTime ? v.toIso8601String() : v),
  ),
  'revision': 1,
  'createdAt': DateTime.utc(2026, 10, 17).toIso8601String(),
  'updatedAt': DateTime.utc(2026, 10, 17).toIso8601String(),
};

void main() {
  test('Repository reads legacy fixed schedules and custom schedules without changing dates', () {
    final old = sampleActivity();
    final group = LecturerActivity(
      id: 'grouped',
      kind: old.kind,
      title: old.title,
      description: old.description,
      studentCount: 7,
      startDate: old.startDate,
      hoursPerWeek: old.hoursPerWeek,
      workMode: old.workMode,
      roleGroups: scheduled().roleGroups,
    );
    for (final a in [old, group, scheduled()]) {
      final read = decodeLecturerActivity(a.id, persisted(a));
      expect(read.content, a.content);
      expect(read.endDate, a.endDate);
    }
  });
  test(
    'Decode rejects tampered legacy periods and non-midnight custom ends',
    () {
      expect(
        () => decodeLecturerActivity(
          'x',
          persisted(sampleActivity())
            ..['endDate'] = DateTime.utc(2026, 12, 18).toIso8601String(),
        ),
        throwsA(isA<ActivityProblem>()),
      );
      expect(
        () => decodeLecturerActivity(
          'x',
          persisted(scheduled())
            ..['endDate'] = DateTime.utc(2026, 12, 18, 1).toIso8601String(),
        ),
        throwsA(isA<ActivityProblem>()),
      );
      expect(
        () => decodeLecturerActivity(
          'x',
          persisted(scheduled())..['schemaVersion'] = 4,
        ),
        throwsA(isA<ActivityProblem>()),
      );
    },
  );
}
