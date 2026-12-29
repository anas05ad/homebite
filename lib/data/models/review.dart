import '../../core/utils/date_format.dart';

class Review {
  const Review({
    required this.id,
    required this.orderId,
    required this.businessId,
    this.productIds = const [],
    required this.customerId,
    required this.customerName,
    required this.rating,
    this.comment = '',
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String businessId;
  final List<String> productIds;
  final String customerId;
  final String customerName;
  final int rating; // 1..5
  final String comment;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'id': id,
        'orderId': orderId,
        'businessId': businessId,
        'productIds': productIds,
        'customerId': customerId,
        'customerName': customerName,
        'rating': rating,
        'comment': comment,
        'createdAt': createdAt,
      };

  factory Review.fromMap(Map<String, dynamic> m) => Review(
        id: m['id'] as String,
        orderId: (m['orderId'] ?? '') as String,
        businessId: m['businessId'] as String,
        productIds: List<String>.from((m['productIds'] as List?) ?? const []),
        customerId: (m['customerId'] ?? '') as String,
        customerName: (m['customerName'] ?? '') as String,
        rating: (m['rating'] ?? 5) as int,
        comment: (m['comment'] ?? '') as String,
        createdAt: AppDate.parse(m['createdAt']),
      );
}
