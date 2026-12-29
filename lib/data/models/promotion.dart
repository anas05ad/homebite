import '../../core/utils/money.dart';

enum PromoType { percent, fixed, freeDelivery }

class Promotion {
  const Promotion({
    required this.id,
    required this.code,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.type,
    this.value = 0,
    this.minSubtotalFils = 0,
    this.maxDiscountFils,
    this.active = true,
    this.businessId,
    this.categoryId,
  });

  final String id;
  final String code;
  final String title;
  final String subtitle;
  final String image;
  final PromoType type;

  /// Percent (e.g. 15) for [PromoType.percent], fils for [PromoType.fixed].
  final int value;
  final int minSubtotalFils;
  final int? maxDiscountFils;
  final bool active;

  /// If set, the code only works for this kitchen.
  final String? businessId;

  /// Where the banner leads when tapped.
  final String? categoryId;

  String get valueLabel => switch (type) {
        PromoType.percent => 'خصم $value٪',
        PromoType.fixed => 'خصم ${Money.format(value)}',
        PromoType.freeDelivery => 'توصيل مجاني',
      };

  /// Returns the discount (fils) or a reason it can't be applied.
  ({int discount, String? error}) evaluate({
    required int subtotalFils,
    required int deliveryFeeFils,
    required String businessId,
  }) {
    if (!active) return (discount: 0, error: 'الكود منتهي');
    if (this.businessId != null && this.businessId != businessId) {
      return (discount: 0, error: 'هاد الكود مش لهاد المطبخ');
    }
    if (subtotalFils < minSubtotalFils) {
      return (
        discount: 0,
        error: 'الكود بشتغل للطلبات فوق ${Money.format(minSubtotalFils)}',
      );
    }
    var d = switch (type) {
      PromoType.percent => (subtotalFils * value / 100).round(),
      PromoType.fixed => value,
      PromoType.freeDelivery => deliveryFeeFils,
    };
    if (maxDiscountFils != null && d > maxDiscountFils!) d = maxDiscountFils!;
    if (d > subtotalFils + deliveryFeeFils) d = subtotalFils + deliveryFeeFils;
    return (discount: d, error: null);
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'title': title,
        'subtitle': subtitle,
        'image': image,
        'type': type.name,
        'value': value,
        'minSubtotalFils': minSubtotalFils,
        'maxDiscountFils': maxDiscountFils,
        'active': active,
        'businessId': businessId,
        'categoryId': categoryId,
      };

  factory Promotion.fromMap(Map<String, dynamic> m) => Promotion(
        id: m['id'] as String,
        code: m['code'] as String,
        title: (m['title'] ?? '') as String,
        subtitle: (m['subtitle'] ?? '') as String,
        image: (m['image'] ?? '') as String,
        type: PromoType.values.firstWhere((t) => t.name == m['type'],
            orElse: () => PromoType.fixed),
        value: (m['value'] ?? 0) as int,
        minSubtotalFils: (m['minSubtotalFils'] ?? 0) as int,
        maxDiscountFils: m['maxDiscountFils'] as int?,
        active: (m['active'] ?? true) as bool,
        businessId: m['businessId'] as String?,
        categoryId: m['categoryId'] as String?,
      );
}
