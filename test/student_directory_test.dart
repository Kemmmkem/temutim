import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_directory.dart';
import 'package:temutim/models/lecturer_activity.dart';

StudentDirectoryEntry ready({bool active = true, int hours = 8}) =>
    StudentDirectoryEntry(
      uid: 'student',
      fullName: 'Nadia',
      programStudyId: 'pgsd',
      skillIds: const ['penulisan'],
      experience: 'Menulis laporan',
      active: active,
      activityTypes: const ['scientific'],
      startDate: DateTime.utc(2026, 10, 1),
      endDate: DateTime.utc(2027, 1, 1),
      hoursPerWeek: hours,
      workModes: const ['Daring'],
    );
LecturerActivity need() => LecturerActivity(
  id: 'activity',
  kind: ActivityKind.scientific,
  title: 'Kajian',
  description: 'Penelitian',
  studentCount: 1,
  startDate: DateTime.utc(2026, 11, 1),
  endDate: DateTime.utc(2026, 12, 1),
  hoursPerWeek: 6,
  workMode: 'Daring',
  revision: 1,
  roleGroups: const [
    ActivityRole.custom(
      id: 'role-0',
      title: 'Penulis',
      quantity: 1,
      skillIds: ['penulisan'],
    ),
  ],
);
void main() {
  test(
    'Only opted-in readiness covering hours, mode, range and skills matches',
    () {
      expect(ready().matchingRoleIndices(need()), [0]);
      expect(ready(active: false).matchingRoleIndices(need()), isEmpty);
      expect(ready(hours: 2).matchingRoleIndices(need()), isEmpty);
    },
  );
  test(
    'Published payload is allowlisted and rejects unknown or private fields',
    () {
      final data = ready().toJson();
      expect(data.keys, isNot(contains('nim')));
      expect(data.keys, isNot(contains('email')));
      expect(data.keys, isNot(contains('portfolio')));
      expect(StudentDirectoryEntry.fromJson('student', data).isValid, true);
      expect(
        () => StudentDirectoryEntry.fromJson('student', {
          ...data,
          'nim': '1234567',
        }),
        throwsFormatException,
      );
      expect(
        () => StudentDirectoryEntry.fromJson('student', {
          ...data,
          'skillIds': ['skill-tidak-dikenal'],
        }),
        throwsFormatException,
      );
    },
  );
}
