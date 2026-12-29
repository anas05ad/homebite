import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/providers.dart';

final myOrdersProvider = StreamProvider<List<Order>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(orderRepositoryProvider).watchCustomerOrders(user.id);
});

final orderProvider = StreamProvider.family<Order?, String>(
  (ref, id) => ref.watch(orderRepositoryProvider).watchOrder(id),
);

final activeOrdersCountProvider = Provider<int>(
  (ref) => (ref.watch(myOrdersProvider).value ?? const []).where((o) => o.status.isActive).length,
);

final myNotificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(userDataRepositoryProvider).watchNotifications(user.id);
});

final unreadNotificationsProvider = Provider<int>(
  (ref) => (ref.watch(myNotificationsProvider).value ?? const []).where((n) => !n.read && !n.forSeller).length,
);
