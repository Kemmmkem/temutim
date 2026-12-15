import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load(),
    (FontLoader(
      'Inter',
    )..addFont(rootBundle.load('assets/temutim/inter-bold.ttf'))).load(),
  ]);
  await testMain();
}
