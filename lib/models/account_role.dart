enum AccountRole {
  student,
  lecturer,
  admin;

  static AccountRole? fromDatabaseValue(Object? value) => switch (value) {
    'student' => AccountRole.student,
    'lecturer' => AccountRole.lecturer,
    'admin' => AccountRole.admin,
    _ => null,
  };
}

