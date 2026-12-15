import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/services/account_service.dart';

void main() {
  test('network timeout explains that the connection should be checked', () {
    expect(accountProblem(TimeoutException('Role lookup timed out')).message, contains('koneksi internet'));
  });
}