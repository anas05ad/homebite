// Regenerates firebase/seed/seed_data.json from the mock catalog.
// Run: flutter test tool/export_seed_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:homebite/data/repositories/mock/mock_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('export seed data for Firestore', () async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final db = MockDatabase(await SharedPreferences.getInstance());
    await db.load();

    final data = {
      'categories': db.categories.values.map((e) => e.toMap()).toList(),
      'businesses': db.businesses.values.map((e) => e.toMap()).toList(),
      'products': db.products.values.map((e) => e.toMap()).toList(),
      'promotions': db.promotions.values.map((e) => e.toMap()).toList(),
      'reviews': db.reviews.values.map((e) => e.toMap()).toList(),
      'settings': {'platform': db.settings.toMap()},
    };
    final json = const JsonEncoder.withIndent('  ').convert(
      jsonDecode(jsonEncode(data, toEncodable: (o) => o is DateTime ? o.toIso8601String() : o)),
    );
    File('firebase/seed/seed_data.json').writeAsStringSync(json);
    expect(db.businesses.length, greaterThan(5));
  });
}
