import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/providers.dart';

class RecentlyViewedController extends Notifier<List<String>> {
  static const _key = 'recently_viewed';
  static const _max = 12;

  @override
  List<String> build() => ref.watch(sharedPrefsProvider).getStringList(_key) ?? const [];

  Future<void> add(String productId) async {
    if (state.isNotEmpty && state.first == productId) return;
    final list = [productId, ...state.where((id) => id != productId)].take(_max).toList();
    state = list;
    await ref.read(sharedPrefsProvider).setStringList(_key, list);
  }
}

final recentlyViewedIdsProvider =
    NotifierProvider<RecentlyViewedController, List<String>>(RecentlyViewedController.new);

final recentlyViewedProductsProvider = Provider<List<Product>>((ref) {
  final ids = ref.watch(recentlyViewedIdsProvider);
  final products = ref.watch(productsProvider).value ?? const [];
  final byId = {for (final p in products) p.id: p};
  return [for (final id in ids) ?byId[id]];
});
