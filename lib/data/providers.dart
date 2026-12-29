import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'models/models.dart';
import 'repositories/repositories.dart';
import 'services/location_service.dart';

/// Overridden in main.dart once the backend is ready.
final backendProvider = Provider<Backend>((ref) => throw UnimplementedError('backendProvider'));
final sharedPrefsProvider =
    Provider<SharedPreferences>((ref) => throw UnimplementedError('sharedPrefsProvider'));

final authRepositoryProvider = Provider<AuthRepository>((ref) => ref.watch(backendProvider).auth);
final catalogRepositoryProvider =
    Provider<CatalogRepository>((ref) => ref.watch(backendProvider).catalog);
final orderRepositoryProvider = Provider<OrderRepository>((ref) => ref.watch(backendProvider).orders);
final userDataRepositoryProvider =
    Provider<UserDataRepository>((ref) => ref.watch(backendProvider).userData);
final sellerRepositoryProvider =
    Provider<SellerRepository>((ref) => ref.watch(backendProvider).seller);
final adminRepositoryProvider = Provider<AdminRepository>((ref) => ref.watch(backendProvider).admin);
final reviewRepositoryProvider =
    Provider<ReviewRepository>((ref) => ref.watch(backendProvider).reviews);
final locationServiceProvider = Provider((ref) => const LocationService());

// ---------- session ----------

final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(authStateProvider).value);

// ---------- catalog ----------

final categoriesProvider = StreamProvider<List<FoodCategory>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchCategories(),
);

final businessesProvider = StreamProvider<List<Business>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchBusinesses(),
);

final productsProvider = StreamProvider<List<Product>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchProducts(),
);

final promotionsProvider = StreamProvider<List<Promotion>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchPromotions(),
);

final settingsProvider = StreamProvider<PlatformSettings>(
  (ref) => ref.watch(catalogRepositoryProvider).watchSettings(),
);

final businessProvider = StreamProvider.family<Business?, String>(
  (ref, id) => ref.watch(catalogRepositoryProvider).watchBusiness(id),
);

final businessProductsProvider = StreamProvider.family<List<Product>, String>(
  (ref, id) => ref.watch(catalogRepositoryProvider).watchBusinessProducts(id),
);

final productProvider = StreamProvider.family<Product?, String>(
  (ref, id) => ref.watch(catalogRepositoryProvider).watchProduct(id),
);

final businessReviewsProvider = StreamProvider.family<List<Review>, String>(
  (ref, id) => ref.watch(reviewRepositoryProvider).watchBusinessReviews(id),
);

final productReviewsProvider = StreamProvider.family<List<Review>, String>(
  (ref, id) => ref.watch(reviewRepositoryProvider).watchProductReviews(id),
);

final categoryNameProvider = Provider.family<String, String>((ref, id) {
  final cats = ref.watch(categoriesProvider).value ?? const [];
  return cats.where((c) => c.id == id).firstOrNull?.name ?? '';
});
