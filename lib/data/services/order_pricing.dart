import '../../core/utils/app_exception.dart';
import '../../core/utils/geo.dart';
import '../../core/utils/money.dart';
import '../models/models.dart';

/// Pure pricing and validation rules shared by the cart UI, the mock
/// backend and tests. The Cloud Function `placeOrder` mirrors this logic.
class OrderPricing {
  OrderPricing._();

  static int deliveryFee(Business business, PlatformSettings settings, int subtotalFils) {
    final free = settings.freeDeliveryOverFils;
    if (free != null && subtotalFils >= free) return 0;
    return business.deliveryFeeFils ?? settings.defaultDeliveryFeeFils;
  }

  static int estimatedMinutes(Business business, {double? lat, double? lng}) {
    final km = (lat == null || lng == null)
        ? 4.0
        : Geo.distanceKm(lat, lng, business.lat, business.lng);
    return business.prepMinutes + Geo.travelMinutes(km);
  }

  /// Rebuilds every cart line from the live product data:
  /// checks availability and stock (rules 5 & 7) and snapshots prices
  /// (rule 8). Throws an [AppException] listing every problem.
  static List<OrderItem> snapshotItems({
    required Business business,
    required List<CartItem> cart,
    required Map<String, Product> liveProducts,
  }) {
    if (cart.isEmpty) throw const AppException('سلتك فاضية');

    final needed = <String, int>{};
    for (final line in cart) {
      if (line.businessId != business.id) {
        throw const AppException('كل الطلب لازم يكون من نفس المطبخ.');
      }
      needed[line.productId] = (needed[line.productId] ?? 0) + line.quantity;
    }

    final problems = <String>[];
    needed.forEach((productId, qty) {
      final p = liveProducts[productId];
      if (p == null || !p.canOrder) {
        final name = p?.name ?? cart.firstWhere((l) => l.productId == productId).name;
        problems.add('«$name» خلص هلأ');
      } else if (qty > p.availableQty) {
        problems.add('باقي ${p.availableQty} بس من «${p.name}»');
      }
    });
    if (problems.isNotEmpty) {
      throw AppException(problems.join('\n'), code: 'stock');
    }

    final items = <OrderItem>[];
    for (final line in cart) {
      final p = liveProducts[line.productId]!;
      var unit = p.priceFils;
      final optionNames = <String>[];
      for (final entry in line.selectedChoices.entries) {
        final group = p.optionGroups.where((g) => g.title == entry.key).firstOrNull;
        final choice = group?.choices.where((c) => c.id == entry.value.id).firstOrNull;
        if (choice == null) {
          throw AppException('تغيّرت خيارات «${p.name}»، احذفه من السلة وضيفه من جديد.',
              code: 'options');
        }
        unit += choice.priceDeltaFils;
        optionNames.add('${group!.title}: ${choice.name}');
      }
      final addonNames = <String>[];
      for (final a in line.addons) {
        final live = p.addons.where((x) => x.id == a.id).firstOrNull;
        if (live == null) {
          throw AppException('الإضافة «${a.name}» ما عادت متوفرة لـ «${p.name}».', code: 'options');
        }
        unit += live.priceFils;
        addonNames.add(live.name);
      }
      items.add(OrderItem(
        productId: p.id,
        name: p.name,
        image: p.image,
        unitPriceFils: unit,
        quantity: line.quantity,
        optionsSummary: [
          ...optionNames,
          if (addonNames.isNotEmpty) 'إضافات: ${addonNames.join('، ')}',
        ].join(' • '),
        note: line.note,
      ));
    }
    return items;
  }

  static void checkMinimum(Business business, int subtotalFils) {
    if (subtotalFils < business.minOrderFils) {
      throw AppException(
        'الحد الأدنى للطلب من ${business.name} هو ${Money.format(business.minOrderFils)}',
        code: 'min_order',
      );
    }
  }

  static void checkBusinessOpenForOrders(Business business) {
    if (!business.isApproved) {
      throw const AppException('هاد المطبخ مش متاح حالياً.');
    }
    if (!business.isAcceptingOrders) {
      throw AppException('${business.name} موقفين استقبال الطلبات هلأ، جرّب بعدين.',
          code: 'paused');
    }
  }
}
