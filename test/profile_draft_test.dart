import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_profile.dart';

void main() {
  test('A restored partial draft preserves untouched server fields and explicit clears', () {
    const server = StudentProfile(
      fullName: 'Nadia',
      nim: '2301847',
      programStudyId: 'pgsd',
      skillIds: ['riset'],
      interestIds: ['hackathon'],
      experience: 'Lama',
      certificate: {'name': 'sertifikat-lama.pdf'},
      portfolio: {'name': 'lama.pdf'},
    );
    const edits = StudentProfile(
      fullName: 'Nadia',
      nim: '2301847',
      programStudyId: 'pgpaud',
      draftFields: ['programStudyId', 'experience', 'certificate', 'portfolio'],
    );
    final restored = StudentProfile.fromJson(edits.toDraftJson());
    final merged = restored.mergeDraftOver(server);
    expect(merged.programStudyId, 'pgpaud');
    expect(merged.skillIds, ['riset']);
    expect(merged.interestIds, ['hackathon']);
    expect(merged.experience, '');
    expect(merged.certificate, isNull);
    expect(merged.portfolio, isNull);
    expect(merged.toJson().containsKey('draftFields'), isFalse);
  });
  test('Legacy registration drafts do not erase existing optional data', () {
    const server = StudentProfile(
      fullName: 'Nadia',
      nim: '2301847',
      experience: 'Penelitian',
      certificate: {'name': 'sertifikat.pdf'},
      portfolio: {'name': 'hasil.pdf'},
    );
    final legacy = StudentProfile.fromJson({
      'schemaVersion': 1,
      'fullName': 'Nadia Putri',
      'nim': '2301847',
    });
    final merged = legacy.mergeDraftOver(server);
    expect(merged.fullName, 'Nadia Putri');
    expect(merged.experience, 'Penelitian');
    expect(merged.certificate?['name'], 'sertifikat.pdf');
    expect(merged.portfolio?['name'], 'hasil.pdf');
  });
}
