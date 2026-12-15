import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_profile.dart';

void main() {
  const profile = StudentProfile(
    fullName: 'Kemal',
    nim: '2303727',
    programStudyId: 'bisnis-digital',
    skillIds: ['frontend', 'desain-ui-ux'],
    interestIds: ['hackathon'],
    experience: 'Membuat aplikasi kampus',
    certificate: {'path': 'certificates/u1/a.pdf', 'name': 'sertifikat.pdf'},
    portfolio: {'path': 'portfolios/u1/b.pdf', 'name': 'portofolio.pdf'},
  );

  test('maps private profile fields to Postgres column names', () {
    expect(profile.toDatabaseRow(), {
      'schema_version': 1,
      'full_name': 'Kemal',
      'nim': '2303727',
      'program_study_id': 'bisnis-digital',
      'skill_ids': ['frontend', 'desain-ui-ux'],
      'interest_ids': ['hackathon'],
      'experience': 'Membuat aplikasi kampus',
      'certificate': {
        'path': 'certificates/u1/a.pdf',
        'name': 'sertifikat.pdf',
      },
      'portfolio': {'path': 'portfolios/u1/b.pdf', 'name': 'portofolio.pdf'},
    });
  });

  test('decodes only the supported profile schema from a database row', () {
    final decoded = StudentProfile.fromDatabaseRow({
      'schema_version': 1,
      'full_name': 'Kemal',
      'nim': '2303727',
      'program_study_id': 'bisnis-digital',
      'skill_ids': ['frontend', 'desain-ui-ux'],
      'interest_ids': ['hackathon'],
      'experience': 'Membuat aplikasi kampus',
      'certificate': null,
      'portfolio': null,
      'revision': 4,
      'updated_at': '2026-10-23T00:00:00Z',
    });

    expect(decoded.fullName, 'Kemal');
    expect(decoded.skillIds, ['frontend', 'desain-ui-ux']);
    expect(decoded.experience, 'Membuat aplikasi kampus');
    expect(decoded.certificate, isNull);
  });

  test('rejects an unsupported database schema version', () {
    expect(
      () => StudentProfile.fromDatabaseRow({'schema_version': 2}),
      throwsA(isA<ProfileProblem>()),
    );
  });
}
