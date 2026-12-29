import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/providers.dart';

final favoritesProvider = StreamProvider<FavoriteIds>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const FavoriteIds());
  return ref.watch(userDataRepositoryProvider).watchFavorites(user.id);
});

final favoriteBusinessesProvider = Provider<List<Business>>((ref) {
  final ids = ref.watch(favoritesProvider).value?.businesses ?? const {};
  final all = ref.watch(businessesProvider).value ?? const [];
  return all.where((b) => ids.contains(b.id)).toList();
});

final favoriteProductsProvider = Provider<List<Product>>((ref) {
  final ids = ref.watch(favoritesProvider).value?.products ?? const {};
  final all = ref.watch(productsProvider).value ?? const [];
  return all.where((p) => ids.contains(p.id)).toList();
});

class FavoritesController {
  FavoritesController(this.ref);
  final Ref ref;

  /// Returns false if the user must log in first.
  Future<bool> toggleBusiness(String id) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;
    await ref.read(userDataRepositoryProvider).toggleFavoriteBusiness(user.id, id);
    return true;
  }

  Future<bool> toggleProduct(String id) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return false;
    await ref.read(userDataRepositoryProvider).toggleFavoriteProduct(user.id, id);
    return true;
  }
}

final favoritesControllerProvider = Provider((ref) => FavoritesController(ref));
