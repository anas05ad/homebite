import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real Arabic font so widget tests lay out text like a device.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final tajawal = FontLoader('Tajawal');
  for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    tajawal.addFont(rootBundle.load('assets/fonts/Tajawal-$w.ttf'));
  }
  await tajawal.load();
  await testMain();
}
