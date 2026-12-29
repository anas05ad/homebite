import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/arabic_text.dart';
import '../../core/utils/geo.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../home/delivery_location_controller.dart';

enum SortBy { recommended, nearest, rating, price, fastest }

extension SortByX on SortBy {
  String get label => switch (this) {
        SortBy.recommended => 'مقترح',
        SortBy.nearest => 'الأقرب',
        SortBy.rating => 'الأعلى تقييماً',
        SortBy.price => 'الأقل سعراً',
        SortBy.fastest => 'الأسرع توصيلاً',
      };
}

class SearchFilters {
  const SearchFilters({
    this.query = '',
    this.categoryId,
    this.sort = SortBy.recommended,
    this.acceptingOnly = false,
    this.cuisine,
    this.area,
  });

  final String query;
  final String? categoryId;
  final SortBy sort;
  final bool acceptingOnly;
  final String? cuisine;
  final String? area;

  int get extraFilterCount => (acceptingOnly ? 1 : 0) + (cuisine != null ? 1 : 0) + (area != null ? 1 : 0);

  SearchFilters copyWith({
    String? query,
    String? categoryId,
    bool clearCategory = false,
    SortBy? sort,
    bool? acceptingOnly,
    String? cuisine,
    bool clearCuisine = false,
    String? area,
    bool clearArea = false,
  }) =>
      SearchFilters(
        query: query ?? this.query,
        categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
        sort: sort ?? this.sort,
        acceptingOnly: acceptingOnly ?? this.acceptingOnly,
        cuisine: clearCuisine ? null : (cuisine ?? this.cuisine),
        area: clearArea ? null : (area ?? this.area),
      );
}

class SearchController extends Notifier<SearchFilters> {
  @override
  SearchFilters build() => const SearchFilters();

  void setQuery(String q) => state = state.copyWith(query: q);
  void setCategory(String? id) =>
      state = id == null ? state.copyWith(clearCategory: true) : state.copyWith(categoryId: id);
  void setSort(SortBy s) => state = state.copyWith(sort: s);
  void setAcceptingOnly(bool v) => state = state.copyWith(acceptingOnly: v);
  void setCuisine(String? c) => state = c == null ? state.copyWith(clearCuisine: true) : state.copyWith(cuisine: c);
  void setArea(String? a) => state = a == null ? state.copyWith(clearArea: true) : state.copyWith(area: a);
  void clearExtras() => state = state.copyWith(acceptingOnly: false, clearCuisine: true, clearArea: true);
}

final searchFiltersProvider = NotifierProvider<SearchController, SearchFilters>(SearchController.new);

final cuisineTagsProvider = Provider<List<String>>((ref) {
  final tags = <String>{};
  for (final b in ref.watch(businessesProvider).value ?? const <Business>[]) {
    tags.addAll(b.cuisineTags);
  }
  return tags.toList()..sort();
});

class SearchResults {
  const SearchResults(this.products, this.businesses);
  final List<Product> products;
  final List<Business> businesses;
}

/// Pure search so it can be unit tested.
SearchResults runSearch({
  required SearchFilters f,
  required List<Business> businesses,
  required List<Product> products,
  required List<FoodCategory> categories,
  required DeliveryLocation location,
}) {
  final catName = {for (final c in categories) c.id: c.name};
  final byId = {for (final b in businesses) b.id: b};

  bool businessPasses(Business b) {
    if (f.acceptingOnly && !b.canReceiveOrders) return false;
    if (f.cuisine != null && !b.cuisineTags.contains(f.cuisine)) return false;
    if (f.area != null && !b.deliversTo(f.area!)) return false;
    return true;
  }

  final q = f.query.trim();

  final matchedBusinesses = businesses.where((b) {
    if (!businessPasses(b)) return false;
    if (f.categoryId != null && !b.categoryIds.contains(f.categoryId)) return false;
    if (q.isEmpty) return true;
    final hay = [
      b.name,
      b.tagline,
      b.description,
      b.area,
      ...b.deliveryAreas,
      ...b.cuisineTags,
      ...b.categoryIds.map((id) => catName[id] ?? ''),
    ].join(' ');
    return ArabicText.matches(hay, q);
  }).toList();

  final matchedProducts = products.where((p) {
    final b = byId[p.businessId];
    if (b == null || !businessPasses(b) || !p.isAvailable) return false;
    if (f.categoryId != null && p.categoryId != f.categoryId) return false;
    if (q.isEmpty) return true;
    final hay = [
      p.name,
      p.description,
      p.businessName,
      ...p.tags,
      catName[p.categoryId] ?? '',
      b.area,
      ...b.cuisineTags,
    ].join(' ');
    return ArabicText.matches(hay, q);
  }).toList();

  double km(Business b) => location.distanceTo(b);
  int eta(Business b) => b.prepMinutes + Geo.travelMinutes(km(b));
  final minPrice = <String, int>{};
  for (final p in products) {
    final cur = minPrice[p.businessId];
    if (cur == null || p.priceFils < cur) minPrice[p.businessId] = p.priceFils;
  }

  int orderable(bool a, bool b) => a == b ? 0 : (a ? -1 : 1);

  matchedBusinesses.sort((a, b) {
    final open = orderable(a.canReceiveOrders, b.canReceiveOrders);
    if (open != 0) return open;
    return switch (f.sort) {
      SortBy.nearest => km(a).compareTo(km(b)),
      SortBy.rating || SortBy.recommended => b.rating.compareTo(a.rating),
      SortBy.price => (minPrice[a.id] ?? 0).compareTo(minPrice[b.id] ?? 0),
      SortBy.fastest => eta(a).compareTo(eta(b)),
    };
  });

  matchedProducts.sort((a, b) {
    final open = orderable(a.canOrder, b.canOrder);
    if (open != 0) return open;
    final ba = byId[a.businessId]!, bb = byId[b.businessId]!;
    return switch (f.sort) {
      SortBy.nearest => km(ba).compareTo(km(bb)),
      SortBy.rating => b.rating.compareTo(a.rating),
      SortBy.recommended => b.soldCount.compareTo(a.soldCount),
      SortBy.price => a.priceFils.compareTo(b.priceFils),
      SortBy.fastest => (a.prepMinutes + Geo.travelMinutes(km(ba))).compareTo(b.prepMinutes + Geo.travelMinutes(km(bb))),
    };
  });

  return SearchResults(matchedProducts, matchedBusinesses);
}

final searchResultsProvider = Provider<AsyncValue<SearchResults>>((ref) {
  final businesses = ref.watch(businessesProvider);
  final products = ref.watch(productsProvider);
  if (businesses.hasError) return AsyncValue.error(businesses.error!, StackTrace.current);
  if (!businesses.hasValue || !products.hasValue) return const AsyncValue.loading();
  return AsyncValue.data(runSearch(
    f: ref.watch(searchFiltersProvider),
    businesses: businesses.value!,
    products: products.value!,
    categories: ref.watch(categoriesProvider).value ?? const [],
    location: ref.watch(deliveryLocationProvider),
  ));
});
