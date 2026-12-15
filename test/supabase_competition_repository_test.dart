import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/competition.dart';
import 'package:temutim/services/supabase_competition_repository.dart';

void main() {
  final row = <String, dynamic>{
    'id': 'comp-1',
    'schema_version': 1,
    'title': 'Lomba Inovasi',
    'organizer': 'Kampus',
    'category': 'Teknologi',
    'level': 'Nasional',
    'description': 'Deskripsi',
    'registration_url': 'https://example.test/register',
    'poster_url': null,
    'registration_deadline': '2027-01-20T10:00:00.000Z',
    'event_start': '2027-02-01T00:00:00.000Z',
    'event_end': '2027-02-03T00:00:00.000Z',
    'publication_at': null,
    'status': 'published',
    'target_audience': ['student'],
    'creator_uid': 'admin-1',
    'last_editor_uid': 'admin-1',
    'created_at': '2026-10-25T00:00:00.000Z',
    'updated_at': '2026-10-25T01:00:00.000Z',
    'published_at': '2026-10-25T01:00:00.000Z',
    'revision': 2,
  };

  test('decodes a competition row without losing status or revision', () {
    final competition = competitionFromDatabaseRow(row);
    expect(competition.id, 'comp-1');
    expect(competition.status, CompetitionStatus.published);
    expect(competition.targetAudience, ['student']);
    expect(competition.revision, 2);
    expect(competition.isVisibleToStudents(DateTime.utc(2027, 1, 1)), isTrue);
  });

  test('rejects unsupported schema and malformed timestamps', () {
    expect(
      () => competitionFromDatabaseRow({...row, 'schema_version': 9}),
      throwsA(isA<CompetitionProblem>()),
    );
    expect(
      () => competitionFromDatabaseRow({...row, 'registration_deadline': 'x'}),
      throwsA(isA<CompetitionProblem>()),
    );
  });
}
