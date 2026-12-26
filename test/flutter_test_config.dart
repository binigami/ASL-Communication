// flutter test runs this file around every test file in this folder. It
// installs the plugin fakes before each test, so no test can hang waiting
// for a camera permission or a voice that does not exist on the computer.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'platform_fakes.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(installPlatformFakes);
  await testMain();
}
