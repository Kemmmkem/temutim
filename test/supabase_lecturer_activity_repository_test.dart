import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_activity.dart';
import 'package:temutim/services/lecturer_activity_repository.dart';
import 'package:temutim/services/supabase_lecturer_activity_repository.dart';

void main() {
  group('lecturerActivityFromDatabaseRow', () {
    final row = <String, dynamic>{
      'id': 'activity-1',
      'lecturer_user_id': 'lecturer-1',
      'type': 'scientific',
      'title': 'Telaah pustaka',
      'description': 'Menganalisis artikel',
      'student_count': 2,
      'schema_version': 3,
      'roles': [
        {
          'title': 'Riset',
          'quantity': 1,
          'skillIds': ['riset'],
        },
        {
          'title': 'Penulisan',
          'quantity': 1,
          'skillIds': ['penulisan'],
        },
      ],
      'start_date': '2026-12-01',
      'end_date': '2027-01-12',
      'hours_per_week': 6,
      'work_mode': 'Hybrid',
      'revision': 2,
      'created_at': '2026-10-25T00:00:00Z',
      'updated_at': '2026-10-25T01:00:00Z',
    };

    test('maps database fields and custom role groups', () {
      final activity = lecturerActivityFromDatabaseRow(row);
      expect(activity.id, 'activity-1');
      expect(activity.kind, ActivityKind.scientific);
      expect(activity.revision, 2);
      expect(activity.startDate, DateTime.utc(2026, 12, 1));
      expect(activity.endDate, DateTime.utc(2027, 1, 12));
      expect(activity.roles.map((role) => role.title), ['Riset', 'Penulisan']);
      expect(activity.isValid, isTrue);
    });

    test('rejects malformed or invalid rows', () {
      expect(
        () => lecturerActivityFromDatabaseRow({...row, 'revision': 0}),
        throwsA(isA<ActivityProblem>()),
      );
      expect(
        () => lecturerActivityFromDatabaseRow({...row, 'type': 'unknown'}),
        throwsA(isA<ActivityProblem>()),
      );
    });
  });
}
