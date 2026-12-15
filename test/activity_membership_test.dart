import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/activity_membership.dart';
void main() {
  test('Choose one lowest free slot and never exceed role capacity', () {
    expect(firstFreePosition(2, {0}), 1);
    expect(firstFreePosition(2, {0, 1}), isNull);
    expect(firstFreePosition(1, {}), 0);
    expect(() => firstFreePosition(101, {}), throwsArgumentError);
  });
}
