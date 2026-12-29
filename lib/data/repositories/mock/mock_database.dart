import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/models.dart';
import 'mock_seed.dart';

/// A tiny in-memory document store that persists to SharedPreferences.
///
/// It mirrors the Firestore collections (users, businesses, products, ...)
/// so the app can run end to end with no backend. Every write calls
/// [commit], which notifies all live queries and saves to disk.
class MockDatabase {
  MockDatabase(this._prefs);

  final SharedPreferences _prefs;
  static const _storageKey = 'homebite_mock_db_v1';

  final _changes = StreamController<void>.broadcast();

  final users = <String, AppUser>{};
  final businesses = <String, Business>{};
  final products = <String, Product>{};
  final categories = <String, FoodCategory>{};
  final orders = <String, Order>{};
  final reviews = <String, Review>{};
  final promotions = <String, Promotion>{};
  final notifications = <String, AppNotification>{};
  final addresses = <String, List<Address>>{};
  final favorites = <String, FavoriteIds>{};
  PlatformSettings settings = const PlatformSettings();
  String? sessionUserId;
  int orderCounter = 1040;

  Stream<void> get changes => _changes.stream;

  Future<void> load() async {
    final raw = _prefs.getString(_storageKey);
    if (raw == null) {
      _seed();
      await _save();
      return;
    }
    try {
      _decode(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      _clear();
      _seed();
      await _save();
    }
  }

  /// Emits the query result now and again after every change.
  Stream<T> watch<T>(T Function() query) async* {
    yield query();
    await for (final _ in _changes.stream) {
      yield query();
    }
  }

  void commit() {
    _changes.add(null);
    unawaited(_save());
  }

  Future<void> reset() async {
    final session = sessionUserId;
    _clear();
    _seed();
    if (session != null && users.containsKey(session)) sessionUserId = session;
    commit();
  }

  void _clear() {
    users.clear();
    businesses.clear();
    products.clear();
    categories.clear();
    orders.clear();
    reviews.clear();
    promotions.clear();
    notifications.clear();
    addresses.clear();
    favorites.clear();
    settings = const PlatformSettings();
    sessionUserId = null;
    orderCounter = 1040;
  }

  void _seed() => MockSeed.populate(this);

  Future<void> _save() async {
    final data = {
      'users': users.values.map((e) => e.toMap()).toList(),
      'businesses': businesses.values.map((e) => e.toMap()).toList(),
      'products': products.values.map((e) => e.toMap()).toList(),
      'categories': categories.values.map((e) => e.toMap()).toList(),
      'orders': orders.values.map((e) => e.toMap()).toList(),
      'reviews': reviews.values.map((e) => e.toMap()).toList(),
      'promotions': promotions.values.map((e) => e.toMap()).toList(),
      'notifications': notifications.values.map((e) => e.toMap()).toList(),
      'addresses': addresses.map((k, v) => MapEntry(k, v.map((a) => a.toMap()).toList())),
      'favorites': favorites.map((k, v) => MapEntry(k, v.toMap())),
      'settings': settings.toMap(),
      'session': sessionUserId,
      'orderCounter': orderCounter,
    };
    final encoded = jsonEncode(
      data,
      toEncodable: (o) => o is DateTime ? o.toIso8601String() : o,
    );
    await _prefs.setString(_storageKey, encoded);
  }

  void _decode(Map<String, dynamic> d) {
    List<Map<String, dynamic>> list(String k) =>
        ((d[k] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

    for (final m in list('users')) {
      final u = AppUser.fromMap(m);
      users[u.id] = u;
    }
    for (final m in list('businesses')) {
      final b = Business.fromMap(m);
      businesses[b.id] = b;
    }
    for (final m in list('products')) {
      final p = Product.fromMap(m);
      products[p.id] = p;
    }
    for (final m in list('categories')) {
      final c = FoodCategory.fromMap(m);
      categories[c.id] = c;
    }
    for (final m in list('orders')) {
      final o = Order.fromMap(m);
      orders[o.id] = o;
    }
    for (final m in list('reviews')) {
      final r = Review.fromMap(m);
      reviews[r.id] = r;
    }
    for (final m in list('promotions')) {
      final p = Promotion.fromMap(m);
      promotions[p.id] = p;
    }
    for (final m in list('notifications')) {
      final n = AppNotification.fromMap(m);
      notifications[n.id] = n;
    }
    ((d['addresses'] as Map?) ?? const {}).forEach((k, v) {
      addresses[k as String] =
          (v as List).map((a) => Address.fromMap(Map<String, dynamic>.from(a as Map))).toList();
    });
    ((d['favorites'] as Map?) ?? const {}).forEach((k, v) {
      favorites[k as String] = FavoriteIds.fromMap(Map<String, dynamic>.from(v as Map));
    });
    if (d['settings'] is Map) {
      settings = PlatformSettings.fromMap(Map<String, dynamic>.from(d['settings'] as Map));
    }
    sessionUserId = d['session'] as String?;
    orderCounter = (d['orderCounter'] ?? 1040) as int;
  }
}
