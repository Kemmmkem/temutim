import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_role_catalog.dart';
import 'package:temutim/models/student_profile.dart';

void main() {
  test('expanded profile choices remain usable by matchmaking', () {
    expect(profileSkills.length, greaterThanOrEqualTo(24));
    expect(competitionInterests.length, greaterThanOrEqualTo(10));
    expect(profileSkills['ai-ml'], 'AI/ML');
    expect(competitionInterests['pkm'], 'PKM');
    expect(
      profileSkills.keys.every(lecturerSkills.containsKey),
      isTrue,
      reason: 'Every profile skill must use a matchmaking skill ID.',
    );
    expect(
      const StudentProfile(
        fullName: 'Nadia',
        nim: '2301847',
        programStudyId: 'bisnis-digital',
        skillIds: ['ai-ml'],
        interestIds: ['pkm'],
      ).isComplete,
      isTrue,
    );
  });
}
