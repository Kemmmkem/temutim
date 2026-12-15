import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/account_role.dart';
import 'package:temutim/services/account_service.dart';

void main() {
  test('database roles map to the matching app roles', () {
    expect(AccountRole.fromDatabaseValue('student'), AccountRole.student);
    expect(AccountRole.fromDatabaseValue('lecturer'), AccountRole.lecturer);
    expect(AccountRole.fromDatabaseValue('admin'), AccountRole.admin);
    expect(AccountRole.fromDatabaseValue('owner'), isNull);
  });

  test('AccountUser derives role from server-provided flags', () {
    const student = AccountUser(uid:'s', email:'s@upi.edu', name:'S', emailVerified:true, isLecturer:false);
    const lecturer = AccountUser(uid:'l', email:'l@upi.edu', name:'L', emailVerified:true, isLecturer:true);
    const admin = AccountUser(uid:'a', email:'a@upi.edu', name:'A', emailVerified:true, isLecturer:false, isAdmin:true);
    expect(student.role, AccountRole.student);
    expect(lecturer.role, AccountRole.lecturer);
    expect(admin.role, AccountRole.admin);
  });
}