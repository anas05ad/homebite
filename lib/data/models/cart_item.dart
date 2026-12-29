import 'product.dart';

/// One line in the cart. A product with different options is a new line.
class CartItem {
  const CartItem({
    required this.lineId,
    required this.productId,
    required this.businessId,
    required this.name,
    required this.image,
    required this.basePriceFils,
    this.selectedChoices = const {},
    this.addons = const [],
    required this.quantity,
    this.note = '',
  });

  final String lineId;
  final String productId;
  final String businessId;
  final String name;
  final String image;
  final int basePriceFils;

  /// Option group title -> chosen choice.
  final Map<String, OptionChoice> selectedChoices;
  final List<Addon> addons;
  final int quantity;
  final String note;

  int get unitPriceFils =>
      basePriceFils +
      selectedChoices.values.fold<int>(0, (s, c) => s + c.priceDeltaFils) +
      addons.fold<int>(0, (s, a) => s + a.priceFils);

  int get lineTotalFils => unitPriceFils * quantity;

  String get optionsSummary => [
        ...selectedChoices.entries.map((e) => '${e.key}: ${e.value.name}'),
        if (addons.isNotEmpty) 'إضافات: ${addons.map((a) => a.name).join('، ')}',
      ].join(' • ');

  /// Same product + same options + same note = same line.
  String get signature =>
      '$productId|${selectedChoices.values.map((c) => c.id).join(',')}|${addons.map((a) => a.id).join(',')}|$note';

  CartItem copyWith({int? quantity, String? note}) => CartItem(
        lineId: lineId,
        productId: productId,
        businessId: businessId,
        name: name,
        image: image,
        basePriceFils: basePriceFils,
        selectedChoices: selectedChoices,
        addons: addons,
        quantity: quantity ?? this.quantity,
        note: note ?? this.note,
      );

  Map<String, dynamic> toMap() => {
        'lineId': lineId,
        'productId': productId,
        'businessId': businessId,
        'name': name,
        'image': image,
        'basePriceFils': basePriceFils,
        'selectedChoices': selectedChoices.map((k, v) => MapEntry(k, v.toMap())),
        'addons': addons.map((a) => a.toMap()).toList(),
        'quantity': quantity,
        'note': note,
      };

  factory CartItem.fromMap(Map<String, dynamic> m) => CartItem(
        lineId: m['lineId'] as String,
        productId: m['productId'] as String,
        businessId: m['businessId'] as String,
        name: m['name'] as String,
        image: (m['image'] ?? '') as String,
        basePriceFils: m['basePriceFils'] as int,
        selectedChoices: ((m['selectedChoices'] as Map?) ?? const {}).map(
          (k, v) => MapEntry(k as String, OptionChoice.fromMap(Map<String, dynamic>.from(v as Map))),
        ),
        addons: ((m['addons'] as List?) ?? const [])
            .map((a) => Addon.fromMap(Map<String, dynamic>.from(a as Map)))
            .toList(),
        quantity: m['quantity'] as int,
        note: (m['note'] ?? '') as String,
      );
}
