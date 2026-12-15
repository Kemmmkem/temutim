import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/services/lecturer_enrollment.dart';

void main() {
  test('lecturer enrollment validates the expected database payload', () {
    final value = LecturerEnrollment.fromMap({
      'schemaVersion': 1,
      'role': 'dosen',
      'fullName': 'Nadia Putri',
      'nip': '123456789012345678',
      'email': 'nadia@upi.edu',
    });
    expect(value.fullName, 'Nadia Putri');
    expect(value.nip, '123456789012345678');
  });

  test('lecturer enrollment rejects malformed NIP or role', () {
    expect(LecturerEnrollment.validNip('123'), isFalse);
    expect(() => LecturerEnrollment.fromMap({
      'schemaVersion': 1, 'role': 'student', 'fullName': 'Nadia',
      'nip': '123456789012345678', 'email': 'nadia@upi.edu',
    }), throwsStateError);
  });
}