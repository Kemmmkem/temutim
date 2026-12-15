import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/account_role.dart';
import 'package:temutim/services/account_service.dart';

void main() {
  test('roles remain distinct for student, lecturer, and admin sessions', () {
    const accounts = [
      AccountUser(uid:'s', email:'s@upi.edu', name:'S', emailVerified:true, isLecturer:false),
      AccountUser(uid:'l', email:'l@upi.edu', name:'L', emailVerified:true, isLecturer:true),
      AccountUser(uid:'a', email:'a@upi.edu', name:'A', emailVerified:true, isLecturer:false, isAdmin:true),
    ];
    expect(accounts.map((account) => account.role), [AccountRole.student, AccountRole.lecturer, AccountRole.admin]);
  });
}