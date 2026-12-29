import 'dart:async';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../../core/constants/app_config.dart';
import '../../../core/utils/app_exception.dart';
import '../../models/models.dart';
import '../../services/order_pricing.dart';
import '../repositories.dart';
import 'mock_database.dart';

const _uuid = Uuid();
Future<void> _latency([int ms = 450]) => Future<void>.delayed(Duration(milliseconds: ms));

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._db);
  final MockDatabase _db;

  @override
  AppUser? get currentUser => _db.users[_db.sessionUserId];

  @override
  Stream<AppUser?> authStateChanges() => _db.watch(() => currentUser);

  @override
  Future<String> sendOtp(String phoneE164) async {
    await _latency(700);
    return 'mock:$phoneE164';
  }

  @override
  Future<AppUser> verifyOtp({
    required String verificationId,
    required String code,
    required String phoneE164,
  }) async {
    await _latency(700);
    if (code.trim() != AppConfig.mockOtpCode) {
      throw const AppException('الرمز غلط، تأكد منه وجرّب كمان مرة.', code: 'invalid_otp');
    }
    var user = _db.users.values.where((u) => u.phone == phoneE164).firstOrNull;
    if (user == null) {
      user = AppUser(id: 'u-${_uuid.v4().substring(0, 8)}', phone: phoneE164, createdAt: DateTime.now());
      _db.users[user.id] = user;
    }
    _db.sessionUserId = user.id;
    _db.commit();
    return user;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    await _latency(800);
    const id = 'u-google-demo';
    final user = _db.users[id] ??
        AppUser(id: id, phone: '', email: 'demo.homebite@gmail.com', createdAt: DateTime.now());
    _db.users[id] = user;
    _db.sessionUserId = id;
    _db.commit();
    return user;
  }

  @override
  Future<AppUser> updateProfile(AppUser user) async {
    await _latency(400);
    final existing = _db.users[user.id];
    // Roles can't be changed from the client.
    final safe = user.copyWith(roles: existing?.roles ?? user.roles);
    _db.users[user.id] = safe;
    _db.commit();
    return safe;
  }

  @override
  Future<void> signOut() async {
    _db.sessionUserId = null;
    _db.commit();
  }
}

class MockCatalogRepository implements CatalogRepository {
  MockCatalogRepository(this._db);
  final MockDatabase _db;

  bool _visible(String businessId) => _db.businesses[businessId]?.isApproved ?? false;

  @override
  Stream<List<FoodCategory>> watchCategories() => _db.watch(
        () => _db.categories.values.toList()..sort((a, b) => a.order.compareTo(b.order)),
      );

  @override
  Stream<List<Business>> watchBusinesses() =>
      _db.watch(() => _db.businesses.values.where((b) => b.isApproved).toList());

  @override
  Stream<Business?> watchBusiness(String id) => _db.watch(() => _db.businesses[id]);

  @override
  Stream<List<Product>> watchProducts() =>
      _db.watch(() => _db.products.values.where((p) => _visible(p.businessId)).toList());

  @override
  Stream<List<Product>> watchBusinessProducts(String businessId) => _db.watch(
        () => _db.products.values.where((p) => p.businessId == businessId).toList(),
      );

  @override
  Stream<Product?> watchProduct(String id) => _db.watch(() => _db.products[id]);

  @override
  Stream<List<Promotion>> watchPromotions() =>
      _db.watch(() => _db.promotions.values.where((p) => p.active).toList());

  @override
  Future<Promotion?> findPromotion(String code) async {
    await _latency(300);
    final c = code.trim().toUpperCase();
    return _db.promotions.values.where((p) => p.code.toUpperCase() == c && p.active).firstOrNull;
  }

  @override
  Stream<PlatformSettings> watchSettings() => _db.watch(() => _db.settings);
}

class MockOrderRepository implements OrderRepository {
  MockOrderRepository(this._db);
  final MockDatabase _db;

  void _notify(String userId, String title, String body, String orderId, {bool seller = false}) {
    final id = 'n-${_uuid.v4()}';
    _db.notifications[id] = AppNotification(
      id: id,
      userId: userId,
      title: title,
      body: body,
      orderId: orderId,
      forSeller: seller,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<Order> placeOrder(OrderDraft d) async {
    await _latency(900);
    final business = _db.businesses[d.businessId];
    if (business == null) throw const AppException('المطبخ مش موجود.');
    OrderPricing.checkBusinessOpenForOrders(business);
    if (!business.deliversTo(d.address.area)) {
      throw AppException('${business.name} ما بوصّل لـ ${d.address.area} حالياً.', code: 'area');
    }

    final items = OrderPricing.snapshotItems(
      business: business,
      cart: d.items,
      liveProducts: _db.products,
    );
    final subtotal = items.fold<int>(0, (s, i) => s + i.lineTotalFils);
    OrderPricing.checkMinimum(business, subtotal);
    final fee = OrderPricing.deliveryFee(business, _db.settings, subtotal);

    var discount = 0;
    String? promoCode;
    if (d.promoCode != null && d.promoCode!.isNotEmpty) {
      final promo = _db.promotions.values
          .where((p) => p.code.toUpperCase() == d.promoCode!.toUpperCase())
          .firstOrNull;
      if (promo == null) throw const AppException('كود الخصم مش موجود.');
      final res = promo.evaluate(subtotalFils: subtotal, deliveryFeeFils: fee, businessId: business.id);
      if (res.error != null) throw AppException(res.error!);
      discount = res.discount;
      promoCode = promo.code;
    }

    // Decrement stock atomically (single-threaded in the mock).
    for (final item in items) {
      final p = _db.products[item.productId]!;
      _db.products[p.id] = p.copyWith(
        availableQty: p.availableQty - item.quantity,
        soldCount: p.soldCount + item.quantity,
      );
    }

    final now = DateTime.now();
    _db.orderCounter++;
    final order = Order(
      id: 'o-${_uuid.v4()}',
      code: 'HB-${_db.orderCounter}',
      customerId: d.customer.id,
      customerName: d.customer.name,
      customerPhone: d.customerPhone,
      businessId: business.id,
      businessOwnerId: business.ownerId,
      businessName: business.name,
      businessLogo: business.logo,
      businessPhone: business.phone,
      items: items,
      subtotalFils: subtotal,
      deliveryFeeFils: fee,
      discountFils: discount,
      promoCode: promoCode,
      address: d.address,
      deliveryNotes: d.deliveryNotes,
      paymentMethod: d.paymentMethod,
      status: OrderStatus.pending,
      statusHistory: [StatusEvent(OrderStatus.pending, now)],
      estimatedMinutes: OrderPricing.estimatedMinutes(business, lat: d.address.lat, lng: d.address.lng),
      createdAt: now,
      updatedAt: now,
    );
    _db.orders[order.id] = order;
    _db.businesses[business.id] = business.copyWith(ordersCount: business.ordersCount + 1);
    _notify(business.ownerId, 'طلب جديد ${order.code}',
        '${order.customerName} طلب ${order.itemCount} أصناف بقيمة ${order.totalFils ~/ 1000} د.أ', order.id,
        seller: true);
    _notify(order.customerId, 'وصلنا طلبك ${order.code}', 'بعتناه لـ ${business.name} وبنستنى موافقتهم.',
        order.id);
    _db.commit();
    return order;
  }

  List<Order> _sorted(Iterable<Order> list) =>
      list.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Stream<List<Order>> watchCustomerOrders(String customerId) =>
      _db.watch(() => _sorted(_db.orders.values.where((o) => o.customerId == customerId)));

  @override
  Stream<List<Order>> watchBusinessOrders(String businessId) =>
      _db.watch(() => _sorted(_db.orders.values.where((o) => o.businessId == businessId)));

  @override
  Stream<Order?> watchOrder(String orderId) => _db.watch(() => _db.orders[orderId]);

  @override
  Future<void> updateStatus(String orderId, OrderStatus status, {String? note}) async {
    await _latency(350);
    final o = _db.orders[orderId];
    if (o == null) throw const AppException('الطلب مش موجود.');
    // Business rule 2: only the kitchen that owns the order can move it
    // (seeded demo kitchens are driven by the simulator).
    final isDemoKitchen = o.businessOwnerId.startsWith('seed-');
    if (!isDemoKitchen && _db.sessionUserId != o.businessOwnerId) {
      throw const AppException('ما عندك صلاحية على هاد الطلب.', code: 'forbidden');
    }
    if (o.status.next != status) {
      throw AppException('ما بصير تنقل الطلب من «${o.status.label}» لـ «${status.label}».');
    }
    final now = DateTime.now();
    _db.orders[orderId] = o.copyWith(
      status: status,
      statusHistory: [...o.statusHistory, StatusEvent(status, now, note)],
      updatedAt: now,
    );
    _notify(o.customerId, '${status.label} • ${o.code}', status.customerMessage, o.id);
    _db.commit();
  }

  @override
  Future<void> cancelOrder(String orderId, {required String reason, required bool bySeller}) async {
    await _latency(400);
    final o = _db.orders[orderId];
    if (o == null) throw const AppException('الطلب مش موجود.');
    if (!o.status.isActive) throw const AppException('الطلب خلص وما بنقدر نلغيه.');
    if (!bySeller && o.status != OrderStatus.pending) {
      throw const AppException('المطبخ بلّش بطلبك، ما بتقدر تلغيه هلأ. تواصل معهم مباشرة.');
    }
    // Put the reserved quantities back.
    for (final item in o.items) {
      final p = _db.products[item.productId];
      if (p != null) {
        _db.products[p.id] = p.copyWith(
          availableQty: p.availableQty + item.quantity,
          soldCount: (p.soldCount - item.quantity).clamp(0, 1 << 30),
        );
      }
    }
    final now = DateTime.now();
    _db.orders[orderId] = o.copyWith(
      status: OrderStatus.cancelled,
      cancelReason: reason,
      statusHistory: [...o.statusHistory, StatusEvent(OrderStatus.cancelled, now, reason)],
      updatedAt: now,
    );
    if (bySeller) {
      _notify(o.customerId, 'انلغى طلبك ${o.code}', 'المطبخ اعتذر عن الطلب: $reason', o.id);
    } else {
      _notify(o.businessOwnerId, 'الزبون لغى الطلب ${o.code}', reason, o.id, seller: true);
    }
    _db.commit();
  }
}

class MockUserDataRepository implements UserDataRepository {
  MockUserDataRepository(this._db);
  final MockDatabase _db;

  @override
  Stream<List<Address>> watchAddresses(String userId) =>
      _db.watch(() => List<Address>.of(_db.addresses[userId] ?? const []));

  @override
  Future<void> saveAddress(String userId, Address address) async {
    await _latency(300);
    final list = List<Address>.of(_db.addresses[userId] ?? const []);
    final i = list.indexWhere((a) => a.id == address.id);
    if (i >= 0) {
      list[i] = address;
    } else {
      list.add(address);
    }
    _db.addresses[userId] = list;
    _db.commit();
  }

  @override
  Future<void> deleteAddress(String userId, String addressId) async {
    _db.addresses[userId] = (_db.addresses[userId] ?? const []).where((a) => a.id != addressId).toList();
    _db.commit();
  }

  @override
  Stream<FavoriteIds> watchFavorites(String userId) =>
      _db.watch(() => _db.favorites[userId] ?? const FavoriteIds());

  @override
  Future<void> toggleFavoriteBusiness(String userId, String businessId) async {
    final f = _db.favorites[userId] ?? const FavoriteIds();
    final set = Set<String>.of(f.businesses);
    set.contains(businessId) ? set.remove(businessId) : set.add(businessId);
    _db.favorites[userId] = FavoriteIds(businesses: set, products: f.products);
    _db.commit();
  }

  @override
  Future<void> toggleFavoriteProduct(String userId, String productId) async {
    final f = _db.favorites[userId] ?? const FavoriteIds();
    final set = Set<String>.of(f.products);
    set.contains(productId) ? set.remove(productId) : set.add(productId);
    _db.favorites[userId] = FavoriteIds(businesses: f.businesses, products: set);
    _db.commit();
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) => _db.watch(
        () => _db.notifications.values.where((n) => n.userId == userId).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );

  @override
  Future<void> markNotificationRead(String userId, String notificationId) async {
    final n = _db.notifications[notificationId];
    if (n == null || n.userId != userId) return;
    _db.notifications[notificationId] = n.markRead();
    _db.commit();
  }

  @override
  Future<void> markAllNotificationsRead(String userId) async {
    for (final n in _db.notifications.values.where((n) => n.userId == userId && !n.read).toList()) {
      _db.notifications[n.id] = n.markRead();
    }
    _db.commit();
  }
}

class MockSellerRepository implements SellerRepository {
  MockSellerRepository(this._db);
  final MockDatabase _db;

  String? get _uid => _db.sessionUserId;

  void _assertOwner(String businessId) {
    final b = _db.businesses[businessId];
    if (b == null || b.ownerId != _uid) {
      // Business rule 1: a seller can only manage their own kitchen.
      throw const AppException('ما عندك صلاحية على هاد المطبخ.', code: 'forbidden');
    }
  }

  @override
  Stream<Business?> watchMyBusiness(String ownerId) =>
      _db.watch(() => _db.businesses.values.where((b) => b.ownerId == ownerId).firstOrNull);

  @override
  Future<Business> registerBusiness(Business business) async {
    await _latency(900);
    final uid = _uid;
    if (uid == null || business.ownerId != uid) {
      throw const AppException('لازم تسجّل دخول أول.');
    }
    final existing = _db.businesses.values.where((b) => b.ownerId == uid).firstOrNull;
    final id = existing?.id ?? 'b-${_uuid.v4().substring(0, 8)}';
    final saved = Business.fromMap({
      ...business.toMap(),
      'id': id,
      'status': BusinessStatus.pending.name,
      'rejectionReason': null,
      'rating': existing?.rating ?? 0.0,
      'reviewCount': existing?.reviewCount ?? 0,
      'ordersCount': existing?.ordersCount ?? 0,
    });
    _db.businesses[id] = saved;
    final user = _db.users[uid];
    if (user != null) {
      _db.users[uid] = user.copyWith(roles: {...user.roles, UserRole.seller});
    }
    for (final admin in _db.users.values.where((u) => u.isAdmin)) {
      final nid = 'n-${_uuid.v4()}';
      _db.notifications[nid] = AppNotification(
        id: nid,
        userId: admin.id,
        title: 'طلب تسجيل مطبخ جديد',
        body: '${saved.name} من ${saved.area} بستنى المراجعة',
        createdAt: DateTime.now(),
      );
    }
    _db.commit();
    return saved;
  }

  @override
  Future<void> updateBusiness(Business business) async {
    await _latency(500);
    _assertOwner(business.id);
    final current = _db.businesses[business.id]!;
    // Status, rating and counters are controlled by the platform, not the seller.
    _db.businesses[business.id] = business.copyWith(
      status: current.status,
      rating: current.rating,
      reviewCount: current.reviewCount,
      ordersCount: current.ordersCount,
    );
    for (final p in _db.products.values.where((p) => p.businessId == business.id).toList()) {
      _db.products[p.id] = p.copyWith(businessName: business.name);
    }
    _db.commit();
  }

  @override
  Future<void> setAcceptingOrders(String businessId, bool accepting) async {
    await _latency(250);
    _assertOwner(businessId);
    _db.businesses[businessId] = _db.businesses[businessId]!.copyWith(isAcceptingOrders: accepting);
    _db.commit();
  }

  @override
  Stream<List<Product>> watchMyProducts(String businessId) => _db.watch(
        () => _db.products.values.where((p) => p.businessId == businessId).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );

  @override
  Future<void> saveProduct(Product product) async {
    await _latency(500);
    _assertOwner(product.businessId);
    final existing = _db.products[product.id];
    if (existing != null && existing.businessId != product.businessId) {
      throw const AppException('ما عندك صلاحية على هاد المنتج.', code: 'forbidden');
    }
    _db.products[product.id] = product.copyWith(
      businessName: _db.businesses[product.businessId]!.name,
      rating: existing?.rating ?? 0,
      reviewCount: existing?.reviewCount ?? 0,
      soldCount: existing?.soldCount ?? 0,
    );
    _db.commit();
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await _latency(300);
    final p = _db.products[productId];
    if (p == null) return;
    _assertOwner(p.businessId);
    _db.products.remove(productId);
    _db.commit();
  }

  @override
  Future<String> uploadFile({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? localPath,
  }) async {
    await _latency(600);
    // The mock keeps the picked file where it is on the device.
    return localPath ?? fileName;
  }
}

class MockAdminRepository implements AdminRepository {
  MockAdminRepository(this._db);
  final MockDatabase _db;

  void _assertAdmin() {
    if (!(_db.users[_db.sessionUserId]?.isAdmin ?? false)) {
      throw const AppException('هاي الصفحة للإدارة بس.', code: 'forbidden');
    }
  }

  void _notifyOwner(Business b, String title, String body) {
    final id = 'n-${_uuid.v4()}';
    _db.notifications[id] = AppNotification(
      id: id,
      userId: b.ownerId,
      title: title,
      body: body,
      forSeller: true,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<String> resolveFileUrl(String pathOrUrl) async => pathOrUrl;

  @override
  Stream<List<Business>> watchAllBusinesses() => _db.watch(
        () => _db.businesses.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );

  @override
  Future<void> approveBusiness(String businessId) async {
    await _latency(400);
    _assertAdmin();
    final b = _db.businesses[businessId]!;
    _db.businesses[businessId] = b.copyWith(status: BusinessStatus.approved, clearRejection: true);
    _notifyOwner(b, 'مبروك! انقبل مطبخك 🎉', '${b.name} صار ظاهر للزبائن وبتقدر تستقبل طلبات.');
    _db.commit();
  }

  @override
  Future<void> rejectBusiness(String businessId, String reason) async {
    await _latency(400);
    _assertAdmin();
    final b = _db.businesses[businessId]!;
    _db.businesses[businessId] = b.copyWith(status: BusinessStatus.rejected, rejectionReason: reason);
    _notifyOwner(b, 'طلب التسجيل بحاجة تعديل', reason);
    _db.commit();
  }

  @override
  Future<void> suspendBusiness(String businessId) async {
    await _latency(400);
    _assertAdmin();
    final b = _db.businesses[businessId]!;
    _db.businesses[businessId] = b.copyWith(status: BusinessStatus.suspended);
    _db.commit();
  }

  @override
  Future<void> updateSettings(PlatformSettings settings) async {
    await _latency(400);
    _assertAdmin();
    _db.settings = settings;
    _db.commit();
  }

  @override
  Stream<({int orders, int deliveredFils, int customers})> watchStats() => _db.watch(() {
        final delivered = _db.orders.values.where((o) => o.status == OrderStatus.delivered);
        return (
          orders: _db.orders.length,
          deliveredFils: delivered.fold<int>(0, (s, o) => s + o.totalFils),
          customers: _db.orders.values.map((o) => o.customerId).toSet().length,
        );
      });
}

class MockReviewRepository implements ReviewRepository {
  MockReviewRepository(this._db);
  final MockDatabase _db;

  List<Review> _sorted(Iterable<Review> r) =>
      r.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Stream<List<Review>> watchBusinessReviews(String businessId) =>
      _db.watch(() => _sorted(_db.reviews.values.where((r) => r.businessId == businessId)));

  @override
  Stream<List<Review>> watchProductReviews(String productId) =>
      _db.watch(() => _sorted(_db.reviews.values.where((r) => r.productIds.contains(productId))));

  @override
  Future<void> submitReview(Review review) async {
    await _latency(500);
    final order = _db.orders[review.orderId];
    if (order == null || order.customerId != review.customerId) {
      throw const AppException('ما بتقدر تقيّم هاد الطلب.');
    }
    if (order.status != OrderStatus.delivered) {
      throw const AppException('بتقدر تقيّم الطلب بعد ما يوصلك.');
    }
    if (order.reviewed) throw const AppException('قيّمت هاد الطلب قبل.');
    _db.reviews[review.id] = review;
    _db.orders[order.id] = order.copyWith(reviewed: true);
    final b = _db.businesses[review.businessId];
    if (b != null) {
      final count = b.reviewCount + 1;
      _db.businesses[b.id] = b.copyWith(
        reviewCount: count,
        rating: ((b.rating * b.reviewCount) + review.rating) / count,
      );
    }
    for (final pid in review.productIds) {
      final p = _db.products[pid];
      if (p == null) continue;
      final count = p.reviewCount + 1;
      _db.products[pid] = p.copyWith(
        reviewCount: count,
        rating: ((p.rating * p.reviewCount) + review.rating) / count,
      );
    }
    _db.commit();
  }
}

/// Moves orders of the seeded demo kitchens through the statuses so the
/// live tracking screen can be tried without a second device.
class MockOrderSimulator {
  MockOrderSimulator(this._db, this._orders);

  final MockDatabase _db;
  final OrderRepository _orders;
  final _timers = <String, Timer>{};
  StreamSubscription<void>? _sub;

  static const _delays = {
    OrderStatus.pending: 6,
    OrderStatus.accepted: 7,
    OrderStatus.preparing: 12,
    OrderStatus.readyForPickup: 6,
    OrderStatus.onTheWay: 14,
  };

  void start() {
    _schedule();
    _sub = _db.changes.listen((_) => _schedule());
  }

  void dispose() {
    _sub?.cancel();
    for (final t in _timers.values) {
      t.cancel();
    }
  }

  void _schedule() {
    for (final o in _db.orders.values) {
      if (!o.status.isActive || !o.businessOwnerId.startsWith('seed-')) continue;
      final key = '${o.id}:${o.status.name}';
      if (_timers.containsKey(key)) continue;
      final next = o.status.next!;
      _timers[key] = Timer(Duration(seconds: _delays[o.status] ?? 8), () {
        final current = _db.orders[o.id];
        if (current != null && current.status == o.status) {
          _orders.updateStatus(o.id, next).catchError((_) {});
        }
      });
    }
  }
}
