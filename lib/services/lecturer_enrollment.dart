class LecturerEnrollment {
  const LecturerEnrollment({
    required this.fullName,
    required this.nip,
    required this.email,
  });
  final String fullName, nip, email;
  static bool validNip(String value) => RegExp(r'^\d{18}$').hasMatch(value);
  factory LecturerEnrollment.fromMap(Map<String, dynamic> data) {
    if (data['schemaVersion'] != 1 ||
        data['role'] != 'dosen' ||
        data['fullName'] is! String ||
        (data['fullName'] as String).trim().isEmpty ||
        data['nip'] is! String ||
        !validNip(data['nip']) ||
        data['email'] is! String) {
      throw StateError('Invalid lecturer enrollment');
    }
    return LecturerEnrollment(
      fullName: data['fullName'],
      nip: data['nip'],
      email: data['email'],
    );
  }
}
