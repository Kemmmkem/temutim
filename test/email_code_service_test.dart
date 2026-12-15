import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/services/email_code_service.dart';

void main() {
  test('optional code delivery retry interval defaults to one minute', () {
    expect(const CodeDelivery().retryAfterSeconds, 60);
  });
}