import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/team_need.dart';

void main() {
  final need = TeamNeed(
    competitionId: 'Business',
    name: 'Tim Kemal',
    role: 'Riset & analisis',
    additionalMembers: 2,
    skills: const ['Riset', 'Pitching'],
    revision: 3,
  );

  test('maps a team need to normalized Postgres columns', () {
    expect(need.toDatabaseRow(), {
      'competition_id': 'Business',
      'competition_category': '',
      'name': 'Tim Kemal',
      'creator_role': 'Riset & analisis',
      'additional_members': 2,
      'needed_skills': ['Riset', 'Pitching'],
      'member_skills': <String, List<String>>{},
      'revision': 3,
    });
  });

  test('decodes a database row and retains the optimistic revision', () {
    final decoded = TeamNeed.fromDatabaseRow({
      'competition_id': 'Business',
      'name': 'Tim Kemal',
      'creator_role': 'Riset & analisis',
      'additional_members': 2,
      'needed_skills': ['Riset', 'Pitching'],
      'revision': 3,
    });
    expect(decoded.competitionId, 'Business');
    expect(decoded.revision, 3);
    expect(decoded.isValid, isTrue);
  });
}
