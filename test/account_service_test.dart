import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/services/account_service.dart';

void main() {
  test('campus email is normalized and restricted to UPI', () {
    expect(campusEmail('  Nadia@UPI.edu '), 'nadia@upi.edu');
    expect(() => campusEmail('nadia@example.com'), throwsA(isA<AccountProblem>()));
  });

  test('network timeout maps to a recoverable connection message', () {
    expect(accountProblem(TimeoutException('timeout')).message, contains('koneksi'));
  });
}