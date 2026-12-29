import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/services/order_pricing.dart';

class CartState {
  const CartState({this.businessId, this.businessName = '', this.items = const [], this.promotion});

  final String? businessId;
  final String businessName;
  final List<CartItem> items;
  final Promotion? promotion;

  bool get isEmpty => items.isEmpty;
  int get count => items.fold<int>(0, (s, i) => s + i.quantity);
  int get subtotalFils => items.fold<int>(0, (s, i) => s + i.lineTotalFils);

  int quantityOf(String productId) =>
      items.where((i) => i.productId == productId).fold<int>(0, (s, i) => s + i.quantity);

  CartState copyWith({List<CartItem>? items, Promotion? promotion, bool clearPromotion = false}) => CartState(
        businessId: businessId,
        businessName: businessName,
        items: items ?? this.items,
        promotion: clearPromotion ? null : (promotion ?? this.promotion),
      );

  Map<String, dynamic> toMap() => {
        'businessId': businessId,
        'businessName': businessName,
        'items': items.map((i) => i.toMap()).toList(),
        'promotion': promotion?.toMap(),
      };

  factory CartState.fromMap(Map<String, dynamic> m) => CartState(
        businessId: m['businessId'] as String?,
        businessName: (m['businessName'] ?? '') as String,
        items: ((m['items'] as List?) ?? const [])
            .map((i) => CartItem.fromMap(Map<String, dynamic>.from(i as Map)))
            .toList(),
        promotion: m['promotion'] == null
            ? null
            : Promotion.fromMap(Map<String, dynamic>.from(m['promotion'] as Map)),
      );
}

enum AddToCartResult { added, otherBusiness, unavailable, notEnoughStock, kitchenPaused }

/// The cart. Business rule 4: one kitchen per checkout.
class CartController extends Notifier<CartState> {
  static const _key = 'cart_v1';
  static const _uuid = Uuid();

  @override
  CartState build() {
    final raw = ref.watch(sharedPrefsProvider).getString(_key);
    if (raw == null) return const CartState();
    try {
      return CartState.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const CartState();
    }
  }

  void _set(CartState s) {
    final next = s.items.isEmpty ? const CartState() : s;
    state = next;
    ref.read(sharedPrefsProvider).setString(_key, jsonEncode(next.toMap()));
  }

  AddToCartResult add({
    required Product product,
    required Business business,
    Map<String, OptionChoice> choices = const {},
    List<Addon> addons = const [],
    int quantity = 1,
    String note = '',
    bool replaceCart = false,
  }) {
    if (!business.canReceiveOrders) return AddToCartResult.kitchenPaused;
    if (!product.canOrder) return AddToCartResult.unavailable;
    if (!replaceCart && state.businessId != null && state.businessId != business.id && !state.isEmpty) {
      return AddToCartResult.otherBusiness;
    }
    final base = replaceCart || state.businessId != business.id
        ? CartState(businessId: business.id, businessName: business.name)
        : state;
    if (base.quantityOf(product.id) + quantity > product.availableQty) {
      return AddToCartResult.notEnoughStock;
    }

    final line = CartItem(
      lineId: _uuid.v4(),
      productId: product.id,
      businessId: business.id,
      name: product.name,
      image: product.image,
      basePriceFils: product.priceFils,
      selectedChoices: choices,
      addons: addons,
      quantity: quantity,
      note: note.trim(),
    );
    final items = List<CartItem>.of(base.items);
    final same = items.indexWhere((i) => i.signature == line.signature);
    if (same >= 0) {
      items[same] = items[same].copyWith(quantity: items[same].quantity + quantity);
    } else {
      items.add(line);
    }
    _set(CartState(
      businessId: business.id,
      businessName: business.name,
      items: items,
      promotion: base.promotion,
    ));
    return AddToCartResult.added;
  }

  /// Returns false when [quantity] exceeds what's in stock.
  bool setQuantity(String lineId, int quantity, {int? maxForProduct}) {
    if (quantity <= 0) {
      remove(lineId);
      return true;
    }
    final items = List<CartItem>.of(state.items);
    final i = items.indexWhere((l) => l.lineId == lineId);
    if (i < 0) return true;
    if (maxForProduct != null) {
      final others = state.quantityOf(items[i].productId) - items[i].quantity;
      if (others + quantity > maxForProduct) return false;
    }
    items[i] = items[i].copyWith(quantity: quantity);
    _set(state.copyWith(items: items));
    return true;
  }

  void updateNote(String lineId, String note) {
    _set(state.copyWith(
      items: [for (final l in state.items) l.lineId == lineId ? l.copyWith(note: note.trim()) : l],
    ));
  }

  void remove(String lineId) =>
      _set(state.copyWith(items: state.items.where((l) => l.lineId != lineId).toList()));

  void clear() => _set(const CartState());

  void applyPromotion(Promotion p) => _set(state.copyWith(promotion: p));

  void removePromotion() => _set(state.copyWith(clearPromotion: true));
}

final cartProvider = NotifierProvider<CartController, CartState>(CartController.new);

class CartSummary {
  const CartSummary({
    required this.business,
    required this.subtotalFils,
    required this.deliveryFeeFils,
    required this.discountFils,
    this.promoError,
  });

  final Business business;
  final int subtotalFils;
  final int deliveryFeeFils;
  final int discountFils;
  final String? promoError;

  int get totalFils => subtotalFils + deliveryFeeFils - discountFils;
  int get missingForMinimum =>
      (business.minOrderFils - subtotalFils).clamp(0, business.minOrderFils);
  bool get meetsMinimum => missingForMinimum == 0;
}

final cartSummaryProvider = Provider<CartSummary?>((ref) {
  final cart = ref.watch(cartProvider);
  if (cart.isEmpty || cart.businessId == null) return null;
  final business = ref.watch(businessProvider(cart.businessId!)).value;
  if (business == null) return null;
  final settings = ref.watch(settingsProvider).value ?? const PlatformSettings();
  final subtotal = cart.subtotalFils;
  final fee = OrderPricing.deliveryFee(business, settings, subtotal);
  var discount = 0;
  String? error;
  if (cart.promotion != null) {
    final r = cart.promotion!.evaluate(subtotalFils: subtotal, deliveryFeeFils: fee, businessId: business.id);
    discount = r.discount;
    error = r.error;
  }
  return CartSummary(
    business: business,
    subtotalFils: subtotal,
    deliveryFeeFils: fee,
    discountFils: discount,
    promoError: error,
  );
});
