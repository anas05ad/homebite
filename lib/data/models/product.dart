import '../../core/utils/date_format.dart';

class OptionChoice {
  const OptionChoice({required this.id, required this.name, this.priceDeltaFils = 0});

  final String id;
  final String name;
  final int priceDeltaFils;

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'priceDelta': priceDeltaFils};

  factory OptionChoice.fromMap(Map<String, dynamic> m) => OptionChoice(
        id: m['id'] as String,
        name: m['name'] as String,
        priceDeltaFils: (m['priceDelta'] ?? 0) as int,
      );
}

/// A single-choice customization group, e.g. "الحجم".
class OptionGroup {
  const OptionGroup({
    required this.id,
    required this.title,
    required this.choices,
    this.required = true,
  });

  final String id;
  final String title;
  final List<OptionChoice> choices;
  final bool required;

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'required': required,
        'choices': choices.map((c) => c.toMap()).toList(),
      };

  factory OptionGroup.fromMap(Map<String, dynamic> m) => OptionGroup(
        id: m['id'] as String,
        title: m['title'] as String,
        required: (m['required'] ?? true) as bool,
        choices: ((m['choices'] as List?) ?? const [])
            .map((c) => OptionChoice.fromMap(Map<String, dynamic>.from(c as Map)))
            .toList(),
      );
}

/// A multi-select extra, e.g. "لبن رايب".
class Addon {
  const Addon({required this.id, required this.name, required this.priceFils});

  final String id;
  final String name;
  final int priceFils;

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'price': priceFils};

  factory Addon.fromMap(Map<String, dynamic> m) => Addon(
        id: m['id'] as String,
        name: m['name'] as String,
        priceFils: (m['price'] ?? 0) as int,
      );
}

class Product {
  const Product({
    required this.id,
    required this.businessId,
    required this.businessName,
    required this.name,
    this.description = '',
    required this.priceFils,
    required this.image,
    required this.categoryId,
    this.unitLabel = '',
    this.tags = const [],
    this.availableQty = 10,
    this.prepMinutes = 45,
    this.isAvailable = true,
    this.optionGroups = const [],
    this.addons = const [],
    this.rating = 0,
    this.reviewCount = 0,
    this.soldCount = 0,
    required this.createdAt,
  });

  final String id;
  final String businessId;
  final String businessName;
  final String name;
  final String description;
  final int priceFils;
  final String image;
  final String categoryId;

  /// What one unit means, e.g. "صحن فردي" or "علبة 12 حبة".
  final String unitLabel;
  final List<String> tags;
  final int availableQty;
  final int prepMinutes;

  /// Seller's manual switch to hide/stop a product.
  final bool isAvailable;
  final List<OptionGroup> optionGroups;
  final List<Addon> addons;
  final double rating;
  final int reviewCount;
  final int soldCount;
  final DateTime createdAt;

  /// Business rule 5: zero quantity cannot be ordered.
  bool get canOrder => isAvailable && availableQty > 0;

  bool get isLowStock => canOrder && availableQty <= 3;

  Product copyWith({
    String? name,
    String? description,
    int? priceFils,
    String? image,
    String? categoryId,
    String? unitLabel,
    List<String>? tags,
    int? availableQty,
    int? prepMinutes,
    bool? isAvailable,
    List<OptionGroup>? optionGroups,
    List<Addon>? addons,
    double? rating,
    int? reviewCount,
    int? soldCount,
    String? businessName,
  }) =>
      Product(
        id: id,
        businessId: businessId,
        businessName: businessName ?? this.businessName,
        name: name ?? this.name,
        description: description ?? this.description,
        priceFils: priceFils ?? this.priceFils,
        image: image ?? this.image,
        categoryId: categoryId ?? this.categoryId,
        unitLabel: unitLabel ?? this.unitLabel,
        tags: tags ?? this.tags,
        availableQty: availableQty ?? this.availableQty,
        prepMinutes: prepMinutes ?? this.prepMinutes,
        isAvailable: isAvailable ?? this.isAvailable,
        optionGroups: optionGroups ?? this.optionGroups,
        addons: addons ?? this.addons,
        rating: rating ?? this.rating,
        reviewCount: reviewCount ?? this.reviewCount,
        soldCount: soldCount ?? this.soldCount,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'businessId': businessId,
        'businessName': businessName,
        'name': name,
        'description': description,
        'priceFils': priceFils,
        'image': image,
        'categoryId': categoryId,
        'unitLabel': unitLabel,
        'tags': tags,
        'availableQty': availableQty,
        'prepMinutes': prepMinutes,
        'isAvailable': isAvailable,
        'optionGroups': optionGroups.map((g) => g.toMap()).toList(),
        'addons': addons.map((a) => a.toMap()).toList(),
        'rating': rating,
        'reviewCount': reviewCount,
        'soldCount': soldCount,
        'createdAt': createdAt,
      };

  factory Product.fromMap(Map<String, dynamic> m) => Product(
        id: m['id'] as String,
        businessId: m['businessId'] as String,
        businessName: (m['businessName'] ?? '') as String,
        name: (m['name'] ?? '') as String,
        description: (m['description'] ?? '') as String,
        priceFils: (m['priceFils'] ?? 0) as int,
        image: (m['image'] ?? '') as String,
        categoryId: (m['categoryId'] ?? '') as String,
        unitLabel: (m['unitLabel'] ?? '') as String,
        tags: List<String>.from((m['tags'] as List?) ?? const []),
        availableQty: (m['availableQty'] ?? 0) as int,
        prepMinutes: (m['prepMinutes'] ?? 45) as int,
        isAvailable: (m['isAvailable'] ?? true) as bool,
        optionGroups: ((m['optionGroups'] as List?) ?? const [])
            .map((g) => OptionGroup.fromMap(Map<String, dynamic>.from(g as Map)))
            .toList(),
        addons: ((m['addons'] as List?) ?? const [])
            .map((a) => Addon.fromMap(Map<String, dynamic>.from(a as Map)))
            .toList(),
        rating: (m['rating'] as num?)?.toDouble() ?? 0,
        reviewCount: (m['reviewCount'] ?? 0) as int,
        soldCount: (m['soldCount'] ?? 0) as int,
        createdAt: AppDate.parse(m['createdAt']),
      );
}
