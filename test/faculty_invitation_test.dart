import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/faculty_invitation.dart';
import 'student_directory_test.dart' show need;
void main() {
  test('Invitation identity is deterministic and cannot collide at tuple boundaries', () {
    expect(facultyInvitationId('a', 'bc', 'd'), facultyInvitationId('a', 'bc', 'd'));
    expect(facultyInvitationId('a', 'bc', 'd'), isNot(facultyInvitationId('ab', 'c', 'd')));
    expect(() => facultyInvitationId('a/b', 'c', 'd'), throwsArgumentError);
  });
  test('Only explicit terminal decisions can be decoded', () {
    expect(FacultyDecision.parse('accepted'), FacultyDecision.accepted);
    expect(() => FacultyDecision.parse('unknown'), throwsFormatException);
  });
  test('Invitation round-trip keeps the reviewed brief and rejects changed identity', () {
    final value = FacultyInvitation(id: facultyInvitationId('lecturer', 'activity', 'student'), lecturerUid: 'lecturer', studentUid: 'student', lecturerName: 'Dosen', studentName: 'Nadia', activity: need(), roleIndex: 0, message: 'Mari bergabung', status: FacultyDecision.pending, createdAt: DateTime.utc(2026, 10, 1), updatedAt: DateTime.utc(2026, 10, 1));
    expect(FacultyInvitation.fromJson(value.id, value.toJson()).role.title, 'Penulis');
    expect(() => FacultyInvitation.fromJson(value.id, {...value.toJson(), 'studentUid': 'other'}), throwsFormatException);
  });
}
