import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homebite/data/backend.dart';
import 'package:homebite/data/providers.dart';
import 'package:homebite/data/repositories/mock/mock_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A fresh seeded mock backend + Riverpod container for each test.
Future<({ProviderContainer container, Backend backend, MockDatabase db})> makeTestApp({
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final backend = await Backend.mock(sp, simulate: false);
  final container = ProviderContainer(overrides: [
    sharedPrefsProvider.overrideWithValue(sp),
    backendProvider.overrideWithValue(backend),
  ]);
  return (container: container, backend: backend, db: backend.mockDatabase!);
}
