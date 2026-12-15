import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_directory.dart';

void main() {
  final entry = StudentDirectoryEntry(
    uid: 'student-uid',
    fullName: 'Nadia Putri',
    programStudyId: 'bisnis-digital',
    skillIds: const ['riset', 'analisis-data'],
    experience: 'Pengalaman privat tidak dipublikasikan',
    active: true,
    activityTypes: const ['scientific'],
    startDate: DateTime.utc(2026, 11, 1),
    endDate: DateTime.utc(2026, 12, 1),
    hoursPerWeek: 5,
    workModes: const ['Hybrid'],
  );

  test('readiness write uses normalized columns and ISO date values', () {
    expect(entry.toDatabaseRow(), {
      'full_name': 'Nadia Putri',
      'program_study_id': 'bisnis-digital',
      'skill_ids': ['riset', 'analisis-data'],
      'experience': 'Pengalaman privat tidak dipublikasikan',
      'active': true,
      'activity_types': ['scientific'],
      'start_date': '2026-11-01',
      'end_date': '2026-12-01',
      'hours_per_week': 5,
      'work_modes': ['Hybrid'],
    });
  });

  test('directory projection omits the private experience field', () {
    final safe = StudentDirectoryEntry.fromDirectoryRow({
      'user_id': 'student-uid',
      'full_name': 'Nadia Putri',
      'program_study_id': 'bisnis-digital',
      'skill_ids': ['riset', 'analisis-data'],
      'active': true,
      'activity_types': ['scientific'],
      'start_date': '2026-11-01',
      'end_date': '2026-12-01',
      'hours_per_week': 5,
      'work_modes': ['Hybrid'],
    });
    expect(safe.uid, 'student-uid');
    expect(safe.experience, isEmpty);
    expect(safe.isValid, isTrue);
  });
}
