import 'dart:typed_data';

import '../models/models.dart';

/// Contracts the UI depends on. There are two implementations:
/// `mock/` (works offline, default) and `firebase/` (production).

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();
  AppUser? get currentUser;

  /// Sends an SMS code. Returns a verification id to pass to [verifyOtp].
  Future<String> sendOtp(String phoneE164);
  Future<AppUser> verifyOtp({
    required String verificationId,
    required String code,
    required String phoneE164,
  });
  Future<AppUser> signInWithGoogle();
  Future<AppUser> updateProfile(AppUser user);
  Future<void> signOut();
}

abstract class CatalogRepository {
  Stream<List<FoodCategory>> watchCategories();

  /// Approved kitchens only.
  Stream<List<Business>> watchBusinesses();
  Stream<Business?> watchBusiness(String id);

  /// All products of approved kitchens.
  Stream<List<Product>> watchProducts();
  Stream<List<Product>> watchBusinessProducts(String businessId);
  Stream<Product?> watchProduct(String id);
  Stream<List<Promotion>> watchPromotions();
  Future<Promotion?> findPromotion(String code);
  Stream<PlatformSettings> watchSettings();
}

/// What the customer is ordering. Prices are NOT trusted from here: the
/// repository recomputes them from the live products and snapshots them.
class OrderDraft {
  const OrderDraft({
    required this.customer,
    required this.customerPhone,
    required this.businessId,
    required this.items,
    required this.address,
    this.deliveryNotes = '',
    this.paymentMethod = PaymentMethod.cash,
    this.promoCode,
  });

  final AppUser customer;
  final String customerPhone;
  final String businessId;
  final List<CartItem> items;
  final Address address;
  final String deliveryNotes;
  final PaymentMethod paymentMethod;
  final String? promoCode;
}

abstract class OrderRepository {
  /// Validates availability again (business rule 7), decrements stock and
  /// stores a price snapshot (rule 8). Throws [AppException] on problems.
  Future<Order> placeOrder(OrderDraft draft);
  Stream<List<Order>> watchCustomerOrders(String customerId);
  Stream<List<Order>> watchBusinessOrders(String businessId);
  Stream<Order?> watchOrder(String orderId);
  Future<void> updateStatus(String orderId, OrderStatus status, {String? note});
  Future<void> cancelOrder(String orderId, {required String reason, required bool bySeller});
}

abstract class UserDataRepository {
  Stream<List<Address>> watchAddresses(String userId);
  Future<void> saveAddress(String userId, Address address);
  Future<void> deleteAddress(String userId, String addressId);

  Stream<FavoriteIds> watchFavorites(String userId);
  Future<void> toggleFavoriteBusiness(String userId, String businessId);
  Future<void> toggleFavoriteProduct(String userId, String productId);

  Stream<List<AppNotification>> watchNotifications(String userId);
  Future<void> markNotificationRead(String userId, String notificationId);
  Future<void> markAllNotificationsRead(String userId);
}

abstract class SellerRepository {
  /// The kitchen owned by [ownerId], in any status.
  Stream<Business?> watchMyBusiness(String ownerId);
  Future<Business> registerBusiness(Business business);
  Future<void> updateBusiness(Business business);
  Future<void> setAcceptingOrders(String businessId, bool accepting);

  /// Includes unavailable and out of stock products.
  Stream<List<Product>> watchMyProducts(String businessId);
  Future<void> saveProduct(Product product);
  Future<void> deleteProduct(String productId);

  /// Uploads an image or document and returns a URL / path to store.
  Future<String> uploadFile({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? localPath,
  });
}

abstract class AdminRepository {
  Stream<List<Business>> watchAllBusinesses();
  Future<void> approveBusiness(String businessId);
  Future<void> rejectBusiness(String businessId, String reason);
  Future<void> suspendBusiness(String businessId);
  Future<void> updateSettings(PlatformSettings settings);
  Stream<({int orders, int deliveredFils, int customers})> watchStats();

  /// Turns a private storage path (e.g. a verification document) into a
  /// viewable URL. Only admins are allowed to read those files.
  Future<String> resolveFileUrl(String pathOrUrl);
}

abstract class ReviewRepository {
  Stream<List<Review>> watchBusinessReviews(String businessId);
  Stream<List<Review>> watchProductReviews(String productId);
  Future<void> submitReview(Review review);
}
