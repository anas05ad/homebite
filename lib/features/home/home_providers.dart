import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/providers.dart';
import 'delivery_location_controller.dart';

/// Kitchens that deliver to the selected area come first everywhere.
final _deliveringBusinessesProvider = Provider<List<Business>>((ref) {
  final loc = ref.watch(deliveryLocationProvider);
  final all = ref.watch(businessesProvider).value ?? const [];
  final delivering = all.where((b) => b.deliversTo(loc.area)).toList();
  return delivering.isEmpty ? all : delivering;
});

final featuredBusinessesProvider = Provider<List<Business>>((ref) {
  final list = List<Business>.of(ref.watch(_deliveringBusinessesProvider));
  list.sort((a, b) {
    if (a.canReceiveOrders != b.canReceiveOrders) return a.canReceiveOrders ? -1 : 1;
    return (b.rating * math.log(b.reviewCount + 2)).compareTo(a.rating * math.log(a.reviewCount + 2));
  });
  return list.take(6).toList();
});

final nearbyBusinessesProvider = Provider<List<Business>>((ref) {
  final loc = ref.watch(deliveryLocationProvider);
  final list = List<Business>.of(ref.watch(businessesProvider).value ?? const []);
  list.sort((a, b) => loc.distanceTo(a).compareTo(loc.distanceTo(b)));
  return list.take(8).toList();
});

List<Product> _orderable(Ref ref) {
  final ids = ref.watch(_deliveringBusinessesProvider).where((b) => b.canReceiveOrders).map((b) => b.id).toSet();
  return (ref.watch(productsProvider).value ?? const [])
      .where((p) => ids.contains(p.businessId) && p.isAvailable)
      .toList();
}

final popularDishesProvider = Provider<List<Product>>((ref) {
  final list = _orderable(ref)
    ..sort((a, b) => (b.rating * math.log(b.reviewCount + 2)).compareTo(a.rating * math.log(a.reviewCount + 2)));
  return list.take(10).toList();
});

final bestSellersProvider = Provider<List<Product>>((ref) {
  final popular = ref.watch(popularDishesProvider).take(4).map((p) => p.id).toSet();
  final list = _orderable(ref).where((p) => !popular.contains(p.id)).toList()
    ..sort((a, b) => b.soldCount.compareTo(a.soldCount));
  return list.take(10).toList();
});
