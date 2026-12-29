class FoodCategory {
  const FoodCategory({
    required this.id,
    required this.name,
    required this.image,
    this.order = 0,
  });

  final String id;
  final String name;
  final String image;
  final int order;

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'image': image, 'order': order};

  factory FoodCategory.fromMap(Map<String, dynamic> m) => FoodCategory(
        id: m['id'] as String,
        name: m['name'] as String,
        image: (m['image'] ?? '') as String,
        order: (m['order'] ?? 0) as int,
      );
}
