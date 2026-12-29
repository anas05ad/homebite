import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../../core/utils/app_exception.dart';
import '../../models/models.dart';
import '../repositories.dart';

/// Firestore collections (see firebase/firestore.rules):
/// users, businesses, products, categories, orders, reviews, addresses,
/// favorites, notifications, promotions, settings/platform.
class Col {
  static const users = 'users';
  static const businesses = 'businesses';
  static const products = 'products';
  static const categories = 'categories';
  static const orders = 'orders';
  static const reviews = 'reviews';
  static const addresses = 'addresses';
  static const favorites = 'favorites';
  static const notifications = 'notifications';
  static const promotions = 'promotions';
  static const settings = 'settings';
}

Map<String, dynamic> _withId(DocumentSnapshot<Map<String, dynamic>> d) => {...?d.data(), 'id': d.id};

AppException _fbError(Object e) {
  if (e is AppException) return e;
  if (e is FirebaseFunctionsException) return AppException(e.message ?? 'صار في مشكلة', code: e.code);
  if (e is FirebaseAuthException) {
    return AppException(
      switch (e.code) {
        'invalid-verification-code' => 'الرمز غلط، تأكد منه وجرّب كمان مرة.',
        'invalid-phone-number' => 'رقم الموبايل مش صحيح.',
        'too-many-requests' => 'جرّبت كتير، استنى شوي وجرّب كمان مرة.',
        'network-request-failed' => 'في مشكلة بالإنترنت.',
        _ => e.message ?? 'صار خطأ بتسجيل الدخول.',
      },
      code: e.code,
    );
  }
  if (e is FirebaseException) {
    return AppException(
      e.code == 'permission-denied' ? 'ما عندك صلاحية لهالعملية.' : (e.message ?? 'صار في مشكلة'),
      code: e.code,
    );
  }
  return const AppException('صار في مشكلة، جرّب كمان مرة.');
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  AppUser? _current;
  ConfirmationResult? _webConfirmation;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection(Col.users).doc(uid);

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().asyncExpand((u) {
        if (u == null) {
          _current = null;
          return Stream<AppUser?>.value(null);
        }
        return _doc(u.uid).snapshots().map((s) {
          final data = s.data();
          _current = data == null
              ? AppUser(id: u.uid, phone: u.phoneNumber ?? '', email: u.email, createdAt: DateTime.now())
              : AppUser.fromMap({...data, 'id': u.uid});
          return _current;
        });
      });

  Future<AppUser> _ensureUserDoc(User u) async {
    final snap = await _doc(u.uid).get();
    if (!snap.exists) {
      final user = AppUser(
        id: u.uid,
        phone: u.phoneNumber ?? '',
        name: u.displayName ?? '',
        email: u.email,
        photoUrl: u.photoURL,
        createdAt: DateTime.now(),
      );
      await _doc(u.uid).set(user.toMap());
      return user;
    }
    return AppUser.fromMap(_withId(snap));
  }

  @override
  Future<String> sendOtp(String phoneE164) async {
    try {
      if (kIsWeb) {
        _webConfirmation = await _auth.signInWithPhoneNumber(phoneE164);
        return 'web';
      }
      final completer = Completer<String>();
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneE164,
        verificationCompleted: (cred) async {
          // Android can verify automatically without the user typing a code.
          await _auth.signInWithCredential(cred);
          if (!completer.isCompleted) completer.complete('auto');
        },
        verificationFailed: (e) {
          if (!completer.isCompleted) completer.completeError(_fbError(e));
        },
        codeSent: (id, _) {
          if (!completer.isCompleted) completer.complete(id);
        },
        codeAutoRetrievalTimeout: (_) {},
      );
      return await completer.future;
    } catch (e) {
      throw _fbError(e);
    }
  }

  @override
  Future<AppUser> verifyOtp({
    required String verificationId,
    required String code,
    required String phoneE164,
  }) async {
    try {
      final UserCredential cred;
      if (verificationId == 'web') {
        cred = await _webConfirmation!.confirm(code);
      } else if (verificationId == 'auto' && _auth.currentUser != null) {
        return await _ensureUserDoc(_auth.currentUser!);
      } else {
        cred = await _auth.signInWithCredential(
          PhoneAuthProvider.credential(verificationId: verificationId, smsCode: code),
        );
      }
      return await _ensureUserDoc(cred.user!);
    } catch (e) {
      throw _fbError(e);
    }
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    try {
      final provider = GoogleAuthProvider();
      final cred = kIsWeb ? await _auth.signInWithPopup(provider) : await _auth.signInWithProvider(provider);
      return await _ensureUserDoc(cred.user!);
    } catch (e) {
      throw _fbError(e);
    }
  }

  @override
  Future<AppUser> updateProfile(AppUser user) async {
    try {
      // Roles are never written by the client (enforced by security rules).
      await _doc(user.id).set({
        'name': user.name,
        'email': user.email,
        'photoUrl': user.photoUrl,
        'phone': user.phone,
      }, SetOptions(merge: true));
      return user;
    } catch (e) {
      throw _fbError(e);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}

class FirestoreCatalogRepository implements CatalogRepository {
  FirestoreCatalogRepository(this._db);
  final FirebaseFirestore _db;

  @override
  Stream<List<FoodCategory>> watchCategories() => _db
      .collection(Col.categories)
      .orderBy('order')
      .snapshots()
      .map((s) => s.docs.map((d) => FoodCategory.fromMap(_withId(d))).toList());

  @override
  Stream<List<Business>> watchBusinesses() => _db
      .collection(Col.businesses)
      .where('status', isEqualTo: BusinessStatus.approved.name)
      .snapshots()
      .map((s) => s.docs.map((d) => Business.fromMap(_withId(d))).toList());

  @override
  Stream<Business?> watchBusiness(String id) => _db
      .collection(Col.businesses)
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Business.fromMap(_withId(d)) : null);

  @override
  Stream<List<Product>> watchProducts() {
    // Only products of approved kitchens are shown.
    final controller = StreamController<List<Product>>();
    Set<String>? approved;
    List<Product>? products;
    void emit() {
      if (approved != null && products != null) {
        controller.add(products!.where((p) => approved!.contains(p.businessId)).toList());
      }
    }

    final subs = <StreamSubscription<dynamic>>[];
    controller.onListen = () {
      subs.add(watchBusinesses().listen((b) {
        approved = b.map((e) => e.id).toSet();
        emit();
      }, onError: controller.addError));
      subs.add(_db.collection(Col.products).snapshots().listen((s) {
        products = s.docs.map((d) => Product.fromMap(_withId(d))).toList();
        emit();
      }, onError: controller.addError));
    };
    controller.onCancel = () async {
      for (final s in subs) {
        await s.cancel();
      }
    };
    return controller.stream;
  }

  @override
  Stream<List<Product>> watchBusinessProducts(String businessId) => _db
      .collection(Col.products)
      .where('businessId', isEqualTo: businessId)
      .snapshots()
      .map((s) => s.docs.map((d) => Product.fromMap(_withId(d))).toList());

  @override
  Stream<Product?> watchProduct(String id) => _db
      .collection(Col.products)
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Product.fromMap(_withId(d)) : null);

  @override
  Stream<List<Promotion>> watchPromotions() => _db
      .collection(Col.promotions)
      .where('active', isEqualTo: true)
      .snapshots()
      .map((s) => s.docs.map((d) => Promotion.fromMap(_withId(d))).toList());

  @override
  Future<Promotion?> findPromotion(String code) async {
    final s = await _db
        .collection(Col.promotions)
        .where('code', isEqualTo: code.trim().toUpperCase())
        .where('active', isEqualTo: true)
        .limit(1)
        .get();
    return s.docs.isEmpty ? null : Promotion.fromMap(_withId(s.docs.first));
  }

  @override
  Stream<PlatformSettings> watchSettings() => _db
      .collection(Col.settings)
      .doc('platform')
      .snapshots()
      .map((d) => d.exists ? PlatformSettings.fromMap(d.data()!) : const PlatformSettings());
}

class FirestoreOrderRepository implements OrderRepository {
  FirestoreOrderRepository(this._db, this._functions);
  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

  CollectionReference<Map<String, dynamic>> get _orders => _db.collection(Col.orders);

  /// Orders are created by the `placeOrder` Cloud Function so stock checks,
  /// stock decrements and price snapshots happen on the server where the
  /// client can't tamper with them.
  @override
  Future<Order> placeOrder(OrderDraft d) async {
    try {
      final result = await _functions.httpsCallable('placeOrder').call<Map<String, dynamic>>({
        'businessId': d.businessId,
        'customerPhone': d.customerPhone,
        'items': [
          for (final i in d.items)
            {
              'productId': i.productId,
              'quantity': i.quantity,
              'choices': i.selectedChoices.map((k, v) => MapEntry(k, v.id)),
              'addonIds': i.addons.map((a) => a.id).toList(),
              'note': i.note,
            }
        ],
        'address': d.address.toMap(),
        'deliveryNotes': d.deliveryNotes,
        'paymentMethod': d.paymentMethod.name,
        'promoCode': d.promoCode,
      });
      final id = result.data['orderId'] as String;
      final snap = await _orders.doc(id).get();
      return Order.fromMap(_withId(snap));
    } catch (e) {
      throw _fbError(e);
    }
  }

  List<Order> _map(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => Order.fromMap(_withId(d))).toList();

  @override
  Stream<List<Order>> watchCustomerOrders(String customerId) => _orders
      .where('customerId', isEqualTo: customerId)
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map(_map);

  @override
  Stream<List<Order>> watchBusinessOrders(String businessId) => _orders
      .where('businessId', isEqualTo: businessId)
      .orderBy('createdAt', descending: true)
      .limit(300)
      .snapshots()
      .map(_map);

  @override
  Stream<Order?> watchOrder(String orderId) =>
      _orders.doc(orderId).snapshots().map((d) => d.exists ? Order.fromMap(_withId(d)) : null);

  @override
  Future<void> updateStatus(String orderId, OrderStatus status, {String? note}) async {
    try {
      await _db.runTransaction((tx) async {
        final ref = _orders.doc(orderId);
        final snap = await tx.get(ref);
        final o = Order.fromMap(_withId(snap));
        if (o.status.next != status) {
          throw AppException('ما بصير تنقل الطلب من «${o.status.label}» لـ «${status.label}».');
        }
        tx.update(ref, {
          'status': status.name,
          'statusHistory': FieldValue.arrayUnion([StatusEvent(status, DateTime.now(), note).toMap()]),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      throw _fbError(e);
    }
  }

  @override
  Future<void> cancelOrder(String orderId, {required String reason, required bool bySeller}) async {
    try {
      // Stock is restored by the onOrderUpdated Cloud Function.
      await _orders.doc(orderId).update({
        'status': OrderStatus.cancelled.name,
        'cancelReason': reason,
        'cancelledBy': bySeller ? 'seller' : 'customer',
        'statusHistory': FieldValue.arrayUnion([StatusEvent(OrderStatus.cancelled, DateTime.now(), reason).toMap()]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw _fbError(e);
    }
  }
}

class FirestoreUserDataRepository implements UserDataRepository {
  FirestoreUserDataRepository(this._db);
  final FirebaseFirestore _db;

  @override
  Stream<List<Address>> watchAddresses(String userId) => _db
      .collection(Col.addresses)
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((s) => s.docs.map((d) => Address.fromMap(_withId(d))).toList());

  @override
  Future<void> saveAddress(String userId, Address address) =>
      _db.collection(Col.addresses).doc(address.id).set({...address.toMap(), 'userId': userId});

  @override
  Future<void> deleteAddress(String userId, String addressId) =>
      _db.collection(Col.addresses).doc(addressId).delete();

  DocumentReference<Map<String, dynamic>> _fav(String uid) => _db.collection(Col.favorites).doc(uid);

  @override
  Stream<FavoriteIds> watchFavorites(String userId) => _fav(userId)
      .snapshots()
      .map((d) => d.exists ? FavoriteIds.fromMap(d.data()!) : const FavoriteIds());

  Future<void> _toggle(String uid, String field, String id) async {
    final snap = await _fav(uid).get();
    final current = List<String>.from((snap.data()?[field] as List?) ?? const []);
    await _fav(uid).set({
      field: current.contains(id) ? FieldValue.arrayRemove([id]) : FieldValue.arrayUnion([id]),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> toggleFavoriteBusiness(String userId, String businessId) =>
      _toggle(userId, 'businesses', businessId);

  @override
  Future<void> toggleFavoriteProduct(String userId, String productId) =>
      _toggle(userId, 'products', productId);

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) => _db
      .collection(Col.notifications)
      .where('userId', isEqualTo: userId)
      .orderBy('createdAt', descending: true)
      .limit(60)
      .snapshots()
      .map((s) => s.docs.map((d) => AppNotification.fromMap(_withId(d))).toList());

  @override
  Future<void> markNotificationRead(String userId, String notificationId) =>
      _db.collection(Col.notifications).doc(notificationId).update({'read': true});

  @override
  Future<void> markAllNotificationsRead(String userId) async {
    final s = await _db
        .collection(Col.notifications)
        .where('userId', isEqualTo: userId)
        .where('read', isEqualTo: false)
        .get();
    final batch = _db.batch();
    for (final d in s.docs) {
      batch.update(d.reference, {'read': true});
    }
    await batch.commit();
  }
}

class FirestoreSellerRepository implements SellerRepository {
  FirestoreSellerRepository(this._db, this._storage, this._auth);
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  @override
  Stream<Business?> watchMyBusiness(String ownerId) => _db
      .collection(Col.businesses)
      .where('ownerId', isEqualTo: ownerId)
      .limit(1)
      .snapshots()
      .map((s) => s.docs.isEmpty ? null : Business.fromMap(_withId(s.docs.first)));

  @override
  Future<Business> registerBusiness(Business business) async {
    try {
      // One kitchen per seller account.
      final id = 'b-${business.ownerId}';
      final ref = _db.collection(Col.businesses).doc(id);
      final existing = await ref.get();
      if (existing.exists) {
        // Re-submission after a rejection: counters and ownership stay as they are.
        final m = business.toMap()
          ..remove('id')
          ..remove('ownerId')
          ..remove('rating')
          ..remove('reviewCount')
          ..remove('ordersCount')
          ..remove('createdAt');
        await ref.update({...m, 'status': BusinessStatus.pending.name, 'rejectionReason': null});
        return Business.fromMap({...existing.data()!, ...m, 'id': id, 'status': 'pending'});
      }
      final data = {
        ...business.toMap(),
        'id': id,
        'status': BusinessStatus.pending.name,
        'rejectionReason': null,
        'rating': 0.0,
        'reviewCount': 0,
        'ordersCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      };
      await ref.set(data);
      return Business.fromMap({...business.toMap(), 'id': id, 'status': 'pending'});
    } catch (e) {
      throw _fbError(e);
    }
  }

  @override
  Future<void> updateBusiness(Business business) async {
    try {
      final m = business.toMap()
        ..remove('status')
        ..remove('rating')
        ..remove('reviewCount')
        ..remove('ordersCount')
        ..remove('createdAt')
        ..remove('ownerId');
      await _db.collection(Col.businesses).doc(business.id).update(m);
    } catch (e) {
      throw _fbError(e);
    }
  }

  @override
  Future<void> setAcceptingOrders(String businessId, bool accepting) =>
      _db.collection(Col.businesses).doc(businessId).update({'isAcceptingOrders': accepting});

  @override
  Stream<List<Product>> watchMyProducts(String businessId) => _db
      .collection(Col.products)
      .where('businessId', isEqualTo: businessId)
      .snapshots()
      .map((s) => s.docs.map((d) => Product.fromMap(_withId(d))).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  @override
  Future<void> saveProduct(Product product) async {
    try {
      final m = product.toMap()
        ..remove('rating')
        ..remove('reviewCount')
        ..remove('soldCount');
      await _db.collection(Col.products).doc(product.id).set(m, SetOptions(merge: true));
    } catch (e) {
      throw _fbError(e);
    }
  }

  @override
  Future<void> deleteProduct(String productId) => _db.collection(Col.products).doc(productId).delete();

  @override
  Future<String> uploadFile({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? localPath,
  }) async {
    try {
      final uid = _auth.currentUser!.uid;
      final ref = _storage.ref('$folder/$uid/${DateTime.now().millisecondsSinceEpoch}_$fileName');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      // Identity documents stay private: store the storage path, never a
      // public download link. Admins resolve it with resolveFileUrl().
      if (folder == 'verification') return ref.fullPath;
      return await ref.getDownloadURL();
    } catch (e) {
      throw _fbError(e);
    }
  }
}

class FirestoreAdminRepository implements AdminRepository {
  FirestoreAdminRepository(this._db, this._storage);
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  @override
  Future<String> resolveFileUrl(String pathOrUrl) async {
    if (pathOrUrl.startsWith('http') || pathOrUrl.startsWith('assets/')) return pathOrUrl;
    return _storage.ref(pathOrUrl).getDownloadURL();
  }

  @override
  Stream<List<Business>> watchAllBusinesses() => _db
      .collection(Col.businesses)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => Business.fromMap(_withId(d))).toList());

  Future<void> _set(String id, Map<String, dynamic> data) =>
      _db.collection(Col.businesses).doc(id).update(data);

  @override
  Future<void> approveBusiness(String businessId) =>
      _set(businessId, {'status': BusinessStatus.approved.name, 'rejectionReason': null});

  @override
  Future<void> rejectBusiness(String businessId, String reason) =>
      _set(businessId, {'status': BusinessStatus.rejected.name, 'rejectionReason': reason});

  @override
  Future<void> suspendBusiness(String businessId) =>
      _set(businessId, {'status': BusinessStatus.suspended.name});

  @override
  Future<void> updateSettings(PlatformSettings settings) =>
      _db.collection(Col.settings).doc('platform').set(settings.toMap());

  @override
  Stream<({int orders, int deliveredFils, int customers})> watchStats() =>
      _db.collection(Col.orders).snapshots().map((s) {
        final orders = s.docs.map((d) => d.data());
        final delivered = orders.where((o) => o['status'] == OrderStatus.delivered.name);
        return (
          orders: s.size,
          deliveredFils: delivered.fold<int>(0, (total, o) => total + ((o['totalFils'] ?? 0) as int)),
          customers: orders.map((o) => o['customerId']).toSet().length,
        );
      });
}

class FirestoreReviewRepository implements ReviewRepository {
  FirestoreReviewRepository(this._db);
  final FirebaseFirestore _db;

  List<Review> _map(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => Review.fromMap(_withId(d))).toList();

  @override
  Stream<List<Review>> watchBusinessReviews(String businessId) => _db
      .collection(Col.reviews)
      .where('businessId', isEqualTo: businessId)
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map(_map);

  @override
  Stream<List<Review>> watchProductReviews(String productId) => _db
      .collection(Col.reviews)
      .where('productIds', arrayContains: productId)
      .orderBy('createdAt', descending: true)
      .limit(30)
      .snapshots()
      .map(_map);

  /// Ratings are aggregated by the onReviewCreated Cloud Function.
  @override
  Future<void> submitReview(Review review) async {
    try {
      // One review per order: the review id is the order id.
      await _db.collection(Col.reviews).doc(review.orderId).set({...review.toMap(), 'id': review.orderId});
    } catch (e) {
      throw _fbError(e);
    }
  }
}
