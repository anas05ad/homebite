import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/providers.dart';

final myBusinessProvider = StreamProvider<Business?>((ref) {
  final uid = ref.watch(currentUserProvider.select((u) => u?.id));
  if (uid == null) return Stream.value(null);
  return ref.watch(sellerRepositoryProvider).watchMyBusiness(uid);
});

final _myBusinessIdProvider = Provider<String?>((ref) => ref.watch(myBusinessProvider.select((b) => b.value?.id)));

/// Business rule 2: a seller only ever loads orders of their own kitchen.
final sellerOrdersProvider = StreamProvider<List<Order>>((ref) {
  final id = ref.watch(_myBusinessIdProvider);
  if (id == null) return Stream.value(const []);
  return ref.watch(orderRepositoryProvider).watchBusinessOrders(id);
});

final sellerProductsProvider = StreamProvider<List<Product>>((ref) {
  final id = ref.watch(_myBusinessIdProvider);
  if (id == null) return Stream.value(const []);
  return ref.watch(sellerRepositoryProvider).watchMyProducts(id);
});

final sellerNewOrdersCountProvider = Provider<int>(
  (ref) => (ref.watch(sellerOrdersProvider).value ?? const []).where((o) => o.status == OrderStatus.pending).length,
);

class BestSeller {
  const BestSeller(this.name, this.quantity, this.revenueFils);
  final String name;
  final int quantity;
  final int revenueFils;
}

class SellerAnalytics {
  const SellerAnalytics({
    required this.totalSalesFils,
    required this.ordersCount,
    required this.deliveredCount,
    required this.cancelledCount,
    required this.todayFils,
    required this.todayOrders,
    required this.thisMonthFils,
    required this.lastMonthFils,
    required this.last7Days,
    required this.bestSellers,
  });

  final int totalSalesFils;
  final int ordersCount;
  final int deliveredCount;
  final int cancelledCount;
  final int todayFils;
  final int todayOrders;
  final int thisMonthFils;
  final int lastMonthFils;

  /// Oldest first.
  final List<({DateTime day, int fils})> last7Days;
  final List<BestSeller> bestSellers;

  int get averageOrderFils => deliveredCount == 0 ? 0 : totalSalesFils ~/ deliveredCount;
}

/// Sales are counted on delivered orders, using the subtotal (food value)
/// so delivery fees and platform discounts don't distort the seller's numbers.
SellerAnalytics computeSellerAnalytics(List<Order> orders, DateTime now) {
  final delivered = orders.where((o) => o.status == OrderStatus.delivered).toList();
  bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
  final today = DateTime(now.year, now.month, now.day);
  final lastMonth = DateTime(now.year, now.month - 1);

  final days = [
    for (var i = 6; i >= 0; i--)
      (
        day: today.subtract(Duration(days: i)),
        fils: delivered
            .where((o) => sameDay(o.createdAt, today.subtract(Duration(days: i))))
            .fold<int>(0, (s, o) => s + o.subtotalFils),
      ),
  ];

  final perProduct = <String, ({String name, int qty, int fils})>{};
  for (final o in delivered) {
    for (final i in o.items) {
      final cur = perProduct[i.productId];
      perProduct[i.productId] = (
        name: i.name,
        qty: (cur?.qty ?? 0) + i.quantity,
        fils: (cur?.fils ?? 0) + i.lineTotalFils,
      );
    }
  }
  final best = perProduct.values.map((e) => BestSeller(e.name, e.qty, e.fils)).toList()
    ..sort((a, b) => b.quantity.compareTo(a.quantity));

  return SellerAnalytics(
    totalSalesFils: delivered.fold(0, (s, o) => s + o.subtotalFils),
    ordersCount: orders.length,
    deliveredCount: delivered.length,
    cancelledCount: orders.where((o) => o.status == OrderStatus.cancelled).length,
    todayFils: delivered.where((o) => sameDay(o.createdAt, today)).fold(0, (s, o) => s + o.subtotalFils),
    todayOrders: orders.where((o) => sameDay(o.createdAt, today)).length,
    thisMonthFils: delivered
        .where((o) => o.createdAt.year == now.year && o.createdAt.month == now.month)
        .fold(0, (s, o) => s + o.subtotalFils),
    lastMonthFils: delivered
        .where((o) => o.createdAt.year == lastMonth.year && o.createdAt.month == lastMonth.month)
        .fold(0, (s, o) => s + o.subtotalFils),
    last7Days: days,
    bestSellers: best.take(5).toList(),
  );
}

final sellerAnalyticsProvider = Provider<SellerAnalytics>(
  (ref) => computeSellerAnalytics(ref.watch(sellerOrdersProvider).value ?? const [], DateTime.now()),
);
