import '../../core/utils/date_format.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    this.orderId,
    this.forSeller = false,
    this.read = false,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final String? orderId;
  final bool forSeller;
  final bool read;
  final DateTime createdAt;

  AppNotification markRead() => AppNotification(
        id: id,
        userId: userId,
        title: title,
        body: body,
        orderId: orderId,
        forSeller: forSeller,
        read: true,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'title': title,
        'body': body,
        'orderId': orderId,
        'forSeller': forSeller,
        'read': read,
        'createdAt': createdAt,
      };

  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
        id: m['id'] as String,
        userId: m['userId'] as String,
        title: (m['title'] ?? '') as String,
        body: (m['body'] ?? '') as String,
        orderId: m['orderId'] as String?,
        forSeller: (m['forSeller'] ?? false) as bool,
        read: (m['read'] ?? false) as bool,
        createdAt: AppDate.parse(m['createdAt']),
      );
}

/// Platform-wide settings controlled by admins (business rule 10).
class PlatformSettings {
  const PlatformSettings({
    this.defaultDeliveryFeeFils = 1500,
    this.freeDeliveryOverFils,
  });

  final int defaultDeliveryFeeFils;
  final int? freeDeliveryOverFils;

  Map<String, dynamic> toMap() => {
        'defaultDeliveryFeeFils': defaultDeliveryFeeFils,
        'freeDeliveryOverFils': freeDeliveryOverFils,
      };

  factory PlatformSettings.fromMap(Map<String, dynamic> m) => PlatformSettings(
        defaultDeliveryFeeFils: (m['defaultDeliveryFeeFils'] ?? 1500) as int,
        freeDeliveryOverFils: m['freeDeliveryOverFils'] as int?,
      );
}

class FavoriteIds {
  const FavoriteIds({this.businesses = const {}, this.products = const {}});

  final Set<String> businesses;
  final Set<String> products;

  Map<String, dynamic> toMap() => {
        'businesses': businesses.toList(),
        'products': products.toList(),
      };

  factory FavoriteIds.fromMap(Map<String, dynamic> m) => FavoriteIds(
        businesses: Set<String>.from((m['businesses'] as List?) ?? const []),
        products: Set<String>.from((m['products'] as List?) ?? const []),
      );
}
