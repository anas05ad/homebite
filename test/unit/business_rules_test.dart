import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homebite/data/backend.dart';
import 'package:homebite/data/repositories/mock/mock_database.dart';
import 'package:homebite/core/utils/app_exception.dart';
import 'package:homebite/data/models/models.dart';
import 'package:homebite/data/repositories/repositories.dart';
import 'package:homebite/features/cart/cart_controller.dart';
import 'package:homebite/features/search/search_controller.dart';
import 'package:homebite/features/home/delivery_location_controller.dart';
import 'package:homebite/features/seller/seller_providers.dart';

import '../helpers.dart';

Address _address(String area) => Address(
      id: 'a1',
      label: 'البيت',
      area: area,
      street: 'شارع الجامعة',
      building: '5',
      lat: 31.99,
      lng: 35.84,
    );

void main() {
  late _App app;

  setUp(() async {
    final a = await makeTestApp();
    app = _App(a.container, a.db, a.backend);
  });

  tearDown(() => app.container.dispose());

  Future<AppUser> signIn(String phone) async {
    final vid = await app.auth.sendOtp(phone);
    final u = await app.auth.verifyOtp(verificationId: vid, code: '123456', phoneE164: phone);
    final named = await app.auth.updateProfile(u.copyWith(name: 'زبون تجريبي'));
    return named;
  }

  group('Cart (rule 4: one kitchen per checkout)', () {
    test('refuses items from a second kitchen until the cart is replaced', () {
      final cart = app.container.read(cartProvider.notifier);
      final umKhaled = app.db.businesses['b-umkhaled']!;
      final lama = app.db.businesses['b-lama']!;
      final maqluba = app.db.products.values.firstWhere((p) => p.name == 'مقلوبة دجاج بيتية');
      final baklava = app.db.products.values.firstWhere((p) => p.businessId == lama.id);

      expect(cart.add(product: maqluba, business: umKhaled), AddToCartResult.added);
      expect(cart.add(product: baklava, business: lama), AddToCartResult.otherBusiness);
      expect(app.container.read(cartProvider).businessId, umKhaled.id);

      expect(cart.add(product: baklava, business: lama, replaceCart: true), AddToCartResult.added);
      final state = app.container.read(cartProvider);
      expect(state.businessId, lama.id);
      expect(state.items.length, 1);
    });

    test('rule 5: zero stock cannot be added, and stock caps quantity', () {
      final cart = app.container.read(cartProvider.notifier);
      final b = app.db.businesses['b-umkhaled']!;
      final soldOut = app.db.products.values.firstWhere((p) => p.businessId == b.id && p.availableQty == 0);
      expect(cart.add(product: soldOut, business: b), AddToCartResult.unavailable);

      final p = app.db.products.values.firstWhere((p) => p.businessId == b.id && p.availableQty > 0);
      expect(cart.add(product: p, business: b, quantity: p.availableQty + 1), AddToCartResult.notEnoughStock);
    });

    test('rule 6: a paused kitchen cannot receive items', () {
      final cart = app.container.read(cartProvider.notifier);
      final fatima = app.db.businesses['b-fatima']!;
      expect(fatima.isAcceptingOrders, isFalse);
      final p = app.db.products.values.firstWhere((p) => p.businessId == fatima.id);
      expect(cart.add(product: p, business: fatima), AddToCartResult.kitchenPaused);
    });

    test('same product with same options merges into one line', () {
      final cart = app.container.read(cartProvider.notifier);
      final b = app.db.businesses['b-umkhaled']!;
      final p = app.db.products.values.firstWhere((p) => p.name == 'مقلوبة دجاج بيتية');
      final small = {p.optionGroups.first.title: p.optionGroups.first.choices.first};
      final family = {p.optionGroups.first.title: p.optionGroups.first.choices.last};
      cart.add(product: p, business: b, choices: small);
      cart.add(product: p, business: b, choices: small);
      cart.add(product: p, business: b, choices: family);
      final state = app.container.read(cartProvider);
      expect(state.items.length, 2);
      expect(state.count, 3);
      expect(state.items.last.unitPriceFils, p.priceFils + p.optionGroups.first.choices.last.priceDeltaFils);
    });
  });

  group('Placing orders', () {
    test('requires an approved, accepting kitchen and stock (rule 7)', () async {
      final user = await signIn('+962799000111');
      final b = app.db.businesses['b-umkhaled']!;
      final p = app.db.products.values.firstWhere((p) => p.businessId == b.id && p.availableQty > 2);
      final line = CartItem(
        lineId: 'l1',
        productId: p.id,
        businessId: b.id,
        name: p.name,
        image: p.image,
        basePriceFils: p.priceFils,
        quantity: 2,
      );

      // Someone else buys most of the stock after it was added to the cart.
      app.db.products[p.id] = p.copyWith(availableQty: 1);
      await expectLater(() => app.orders.placeOrder(OrderDraft(
          customer: user,
          customerPhone: user.phone,
          businessId: b.id,
          items: [line],
          address: _address('خلدا'),
        )),
        throwsA(isA<AppException>().having((e) => e.message, 'message', contains('باقي 1'))),
      );
    });

    test('snapshots prices (rule 8), decrements stock and restores it on cancel', () async {
      final user = await signIn('+962799000222');
      final b = app.db.businesses['b-umkhaled']!;
      final p = app.db.products.values.firstWhere((p) => p.name == 'مقلوبة دجاج بيتية');
      final stockBefore = p.availableQty;
      final family = p.optionGroups.first.choices.last;

      final order = await app.orders.placeOrder(OrderDraft(
        customer: user,
        customerPhone: user.phone,
        businessId: b.id,
        items: [
          CartItem(
            lineId: 'l1',
            productId: p.id,
            businessId: b.id,
            name: p.name,
            image: p.image,
            basePriceFils: 1, // a tampered client price is ignored
            selectedChoices: {p.optionGroups.first.title: family},
            quantity: 2,
          ),
        ],
        address: _address('خلدا'),
      ));

      expect(order.items.single.unitPriceFils, p.priceFils + family.priceDeltaFils);
      expect(order.subtotalFils, (p.priceFils + family.priceDeltaFils) * 2);
      expect(order.deliveryFeeFils, app.db.settings.defaultDeliveryFeeFils);
      expect(app.db.products[p.id]!.availableQty, stockBefore - 2);

      // Seller doubles the price later: the order keeps its snapshot.
      app.db.products[p.id] = app.db.products[p.id]!.copyWith(priceFils: p.priceFils * 2);
      expect(app.db.orders[order.id]!.items.single.unitPriceFils, p.priceFils + family.priceDeltaFils);

      await app.orders.cancelOrder(order.id, reason: 'غيّرت رأيي', bySeller: false);
      expect(app.db.orders[order.id]!.status, OrderStatus.cancelled);
      expect(app.db.products[p.id]!.availableQty, stockBefore);
    });

    test('enforces the minimum order and delivery areas', () async {
      final user = await signIn('+962799000333');
      final b = app.db.businesses['b-umahmad']!;
      final p = app.db.products.values.firstWhere((p) => p.businessId == b.id && p.priceFils < b.minOrderFils);
      final line = CartItem(
        lineId: 'l1', productId: p.id, businessId: b.id, name: p.name, image: '', basePriceFils: p.priceFils, quantity: 1,
        selectedChoices: {for (final g in p.optionGroups) g.title: g.choices.first},
      );
      await expectLater(() => app.orders.placeOrder(OrderDraft(
            customer: user, customerPhone: user.phone, businessId: b.id, items: [line], address: _address('طبربور'))),
        throwsA(isA<AppException>().having((e) => e.code, 'code', 'min_order')),
      );
      await expectLater(() => app.orders.placeOrder(OrderDraft(
            customer: user, customerPhone: user.phone, businessId: b.id, items: [line], address: _address('إربد'))),
        throwsA(isA<AppException>().having((e) => e.code, 'code', 'area')),
      );
    });
  });

  group('Sellers (rules 1 & 2)', () {
    test('only the owning kitchen can move an order, one step at a time', () async {
      final pending = app.db.orders.values.firstWhere((o) => o.status == OrderStatus.pending);

      await signIn('+962799000444'); // a random customer
      await expectLater(() => app.orders.updateStatus(pending.id, OrderStatus.accepted), throwsA(isA<AppException>()));

      await signIn('+962791111111'); // أم خالد
      await expectLater(() => app.orders.updateStatus(pending.id, OrderStatus.preparing), throwsA(isA<AppException>()));
      await app.orders.updateStatus(pending.id, OrderStatus.accepted);
      expect(app.db.orders[pending.id]!.status, OrderStatus.accepted);
      expect(app.db.orders[pending.id]!.statusHistory.length, 2);
    });

    test('a seller cannot edit another kitchen\'s products', () async {
      await signIn('+962791111111');
      final other = app.db.products.values.firstWhere((p) => p.businessId == 'b-lama');
      await expectLater(() => app.seller.saveProduct(other.copyWith(priceFils: 1)), throwsA(isA<AppException>()));
      await expectLater(() => app.seller.deleteProduct(other.id), throwsA(isA<AppException>()));
      await expectLater(() => app.seller.setAcceptingOrders('b-lama', false), throwsA(isA<AppException>()));
    });

    test('new kitchens start pending and are hidden until approved (rule 9)', () async {
      final user = await signIn('+962780001234');
      final b = await app.seller.registerBusiness(Business(
        id: 'new',
        ownerId: user.id,
        name: 'مطبخ تجريبي',
        logo: '',
        cover: '',
        area: 'خلدا',
        lat: 0,
        lng: 0,
        phone: user.phone,
        createdAt: DateTime.now(),
        status: BusinessStatus.approved, // can't self-approve
      ));
      expect(app.db.businesses[b.id]!.status, BusinessStatus.pending);
      expect(app.db.users[user.id]!.isSeller, isTrue);
    });
  });

  test('reviews are allowed once, after delivery, and update the rating', () async {
    final user = await signIn('+962799000555');
    final b = app.db.businesses['b-umkhaled']!;
    final p = app.db.products.values.firstWhere((p) => p.businessId == b.id && p.availableQty > 0 && p.optionGroups.isEmpty);
    final order = await app.orders.placeOrder(OrderDraft(
      customer: user,
      customerPhone: user.phone,
      businessId: b.id,
      items: [
        CartItem(lineId: 'l', productId: p.id, businessId: b.id, name: p.name, image: '', basePriceFils: p.priceFils, quantity: 1),
      ],
      address: _address('خلدا'),
    ));
    Review review() => Review(
          id: 'r-${DateTime.now().microsecondsSinceEpoch}',
          orderId: order.id,
          businessId: b.id,
          productIds: [p.id],
          customerId: user.id,
          customerName: user.name,
          rating: 1,
          createdAt: DateTime.now(),
        );
    await expectLater(() => app.reviews.submitReview(review()), throwsA(isA<AppException>()));

    app.db.orders[order.id] = app.db.orders[order.id]!.copyWith(status: OrderStatus.delivered);
    final before = app.db.businesses[b.id]!;
    await app.reviews.submitReview(review());
    final after = app.db.businesses[b.id]!;
    expect(after.reviewCount, before.reviewCount + 1);
    expect(after.rating, lessThan(before.rating));
    await expectLater(() => app.reviews.submitReview(review()), throwsA(isA<AppException>()));
  });

  test('search finds dishes by Arabic name and filters paused kitchens', () {
    final results = runSearch(
      f: const SearchFilters(query: 'مقلوبه'),
      businesses: app.db.businesses.values.where((b) => b.isApproved).toList(),
      products: app.db.products.values.toList(),
      categories: app.db.categories.values.toList(),
      location: const DeliveryLocation(area: 'خلدا', lat: 31.99, lng: 35.84),
    );
    expect(results.products.map((p) => p.name), contains('مقلوبة دجاج بيتية'));

    final accepting = runSearch(
      f: const SearchFilters(acceptingOnly: true),
      businesses: app.db.businesses.values.where((b) => b.isApproved).toList(),
      products: app.db.products.values.toList(),
      categories: app.db.categories.values.toList(),
      location: const DeliveryLocation(area: 'خلدا', lat: 31.99, lng: 35.84),
    );
    expect(accepting.businesses.any((b) => b.id == 'b-fatima'), isFalse);
    expect(accepting.businesses.any((b) => b.id == 'b-teta'), isFalse);
  });

  test('seller analytics count delivered food value only', () {
    final orders = app.db.orders.values.where((o) => o.businessId == 'b-umkhaled').toList();
    final a = computeSellerAnalytics(orders, DateTime.now());
    final delivered = orders.where((o) => o.status == OrderStatus.delivered);
    expect(a.totalSalesFils, delivered.fold<int>(0, (s, o) => s + o.subtotalFils));
    expect(a.deliveredCount, delivered.length);
    expect(a.cancelledCount, 1);
    expect(a.last7Days.length, 7);
    expect(a.bestSellers, isNotEmpty);
  });
}

class _App {
  _App(this.container, this.db, Backend backend)
      : orders = backend.orders,
        auth = backend.auth,
        seller = backend.seller,
        reviews = backend.reviews;

  final ProviderContainer container;
  final MockDatabase db;
  final OrderRepository orders;
  final AuthRepository auth;
  final SellerRepository seller;
  final ReviewRepository reviews;
}
