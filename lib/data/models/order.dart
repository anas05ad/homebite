import '../../core/utils/date_format.dart';
import 'address.dart';

enum OrderStatus { pending, accepted, preparing, readyForPickup, onTheWay, delivered, cancelled }

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
        OrderStatus.pending => 'بانتظار الموافقة',
        OrderStatus.accepted => 'تم قبول الطلب',
        OrderStatus.preparing => 'قيد التحضير',
        OrderStatus.readyForPickup => 'جاهز للاستلام',
        OrderStatus.onTheWay => 'بالطريق إلك',
        OrderStatus.delivered => 'توصّل',
        OrderStatus.cancelled => 'ملغي',
      };

  /// Friendly line shown on the tracking screen.
  String get customerMessage => switch (this) {
        OrderStatus.pending => 'بعتنا طلبك للمطبخ، استنى شوي لحتى يوافقوا عليه.',
        OrderStatus.accepted => 'المطبخ وافق على طلبك وراح يبلشوا فيه قريب.',
        OrderStatus.preparing => 'أكلك عالنار هلأ، وبتحضّر بكل محبة.',
        OrderStatus.readyForPickup => 'طلبك جاهز وبستنى المندوب يستلمه.',
        OrderStatus.onTheWay => 'المندوب طالع لعندك، جهّز حالك!',
        OrderStatus.delivered => 'صحتين وعافية! نتمنى يكون عجبك الأكل.',
        OrderStatus.cancelled => 'للأسف انلغى الطلب.',
      };

  /// Label for the seller button that moves the order to this status.
  String get sellerAction => switch (this) {
        OrderStatus.accepted => 'اقبل الطلب',
        OrderStatus.preparing => 'بلّش التحضير',
        OrderStatus.readyForPickup => 'الطلب جاهز',
        OrderStatus.onTheWay => 'طلع للتوصيل',
        OrderStatus.delivered => 'تم التوصيل',
        _ => label,
      };

  bool get isActive => this != OrderStatus.delivered && this != OrderStatus.cancelled;

  /// The status a seller can move the order to next, or null at the end.
  OrderStatus? get next => switch (this) {
        OrderStatus.pending => OrderStatus.accepted,
        OrderStatus.accepted => OrderStatus.preparing,
        OrderStatus.preparing => OrderStatus.readyForPickup,
        OrderStatus.readyForPickup => OrderStatus.onTheWay,
        OrderStatus.onTheWay => OrderStatus.delivered,
        _ => null,
      };

  static const progressSteps = [
    OrderStatus.pending,
    OrderStatus.accepted,
    OrderStatus.preparing,
    OrderStatus.readyForPickup,
    OrderStatus.onTheWay,
    OrderStatus.delivered,
  ];
}

enum PaymentMethod { cash, online }

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.cash => 'كاش عند الاستلام',
        PaymentMethod.online => 'دفع إلكتروني',
      };
}

/// Price snapshot of one ordered product (business rule 8): later price
/// changes on the product never affect existing orders.
class OrderItem {
  const OrderItem({
    required this.productId,
    required this.name,
    required this.image,
    required this.unitPriceFils,
    required this.quantity,
    this.optionsSummary = '',
    this.note = '',
  });

  final String productId;
  final String name;
  final String image;
  final int unitPriceFils;
  final int quantity;
  final String optionsSummary;
  final String note;

  int get lineTotalFils => unitPriceFils * quantity;

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'name': name,
        'image': image,
        'unitPriceFils': unitPriceFils,
        'quantity': quantity,
        'optionsSummary': optionsSummary,
        'note': note,
      };

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        productId: m['productId'] as String,
        name: (m['name'] ?? '') as String,
        image: (m['image'] ?? '') as String,
        unitPriceFils: (m['unitPriceFils'] ?? 0) as int,
        quantity: (m['quantity'] ?? 1) as int,
        optionsSummary: (m['optionsSummary'] ?? '') as String,
        note: (m['note'] ?? '') as String,
      );
}

class StatusEvent {
  const StatusEvent(this.status, this.at, [this.note]);

  final OrderStatus status;
  final DateTime at;
  final String? note;

  Map<String, dynamic> toMap() => {'status': status.name, 'at': at, 'note': note};

  factory StatusEvent.fromMap(Map<String, dynamic> m) => StatusEvent(
        OrderStatus.values.firstWhere((s) => s.name == m['status'],
            orElse: () => OrderStatus.pending),
        AppDate.parse(m['at']),
        m['note'] as String?,
      );
}

class Order {
  const Order({
    required this.id,
    required this.code,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.businessId,
    required this.businessOwnerId,
    required this.businessName,
    required this.businessLogo,
    this.businessPhone = '',
    required this.items,
    required this.subtotalFils,
    required this.deliveryFeeFils,
    this.discountFils = 0,
    this.promoCode,
    required this.address,
    this.deliveryNotes = '',
    this.paymentMethod = PaymentMethod.cash,
    required this.status,
    required this.statusHistory,
    required this.estimatedMinutes,
    this.cancelReason,
    this.reviewed = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String code;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String businessId;
  final String businessOwnerId;
  final String businessName;
  final String businessLogo;
  final String businessPhone;
  final List<OrderItem> items;
  final int subtotalFils;
  final int deliveryFeeFils;
  final int discountFils;
  final String? promoCode;
  final Address address;
  final String deliveryNotes;
  final PaymentMethod paymentMethod;
  final OrderStatus status;
  final List<StatusEvent> statusHistory;
  final int estimatedMinutes;
  final String? cancelReason;
  final bool reviewed;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get totalFils => subtotalFils + deliveryFeeFils - discountFils;

  int get itemCount => items.fold(0, (s, i) => s + i.quantity);

  DateTime? timeOf(OrderStatus s) {
    for (final e in statusHistory) {
      if (e.status == s) return e.at;
    }
    return null;
  }

  DateTime get estimatedArrival => createdAt.add(Duration(minutes: estimatedMinutes));

  Order copyWith({
    OrderStatus? status,
    List<StatusEvent>? statusHistory,
    String? cancelReason,
    bool? reviewed,
    DateTime? updatedAt,
  }) =>
      Order(
        id: id,
        code: code,
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        businessId: businessId,
        businessOwnerId: businessOwnerId,
        businessName: businessName,
        businessLogo: businessLogo,
        businessPhone: businessPhone,
        items: items,
        subtotalFils: subtotalFils,
        deliveryFeeFils: deliveryFeeFils,
        discountFils: discountFils,
        promoCode: promoCode,
        address: address,
        deliveryNotes: deliveryNotes,
        paymentMethod: paymentMethod,
        status: status ?? this.status,
        statusHistory: statusHistory ?? this.statusHistory,
        estimatedMinutes: estimatedMinutes,
        cancelReason: cancelReason ?? this.cancelReason,
        reviewed: reviewed ?? this.reviewed,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'customerId': customerId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'businessId': businessId,
        'businessOwnerId': businessOwnerId,
        'businessName': businessName,
        'businessLogo': businessLogo,
        'businessPhone': businessPhone,
        'items': items.map((i) => i.toMap()).toList(),
        'productIds': items.map((i) => i.productId).toList(),
        'subtotalFils': subtotalFils,
        'deliveryFeeFils': deliveryFeeFils,
        'discountFils': discountFils,
        'totalFils': totalFils,
        'promoCode': promoCode,
        'address': address.toMap(),
        'deliveryNotes': deliveryNotes,
        'paymentMethod': paymentMethod.name,
        'status': status.name,
        'statusHistory': statusHistory.map((e) => e.toMap()).toList(),
        'estimatedMinutes': estimatedMinutes,
        'cancelReason': cancelReason,
        'reviewed': reviewed,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory Order.fromMap(Map<String, dynamic> m) => Order(
        id: m['id'] as String,
        code: (m['code'] ?? '') as String,
        customerId: m['customerId'] as String,
        customerName: (m['customerName'] ?? '') as String,
        customerPhone: (m['customerPhone'] ?? '') as String,
        businessId: m['businessId'] as String,
        businessOwnerId: (m['businessOwnerId'] ?? '') as String,
        businessName: (m['businessName'] ?? '') as String,
        businessLogo: (m['businessLogo'] ?? '') as String,
        businessPhone: (m['businessPhone'] ?? '') as String,
        items: ((m['items'] as List?) ?? const [])
            .map((i) => OrderItem.fromMap(Map<String, dynamic>.from(i as Map)))
            .toList(),
        subtotalFils: (m['subtotalFils'] ?? 0) as int,
        deliveryFeeFils: (m['deliveryFeeFils'] ?? 0) as int,
        discountFils: (m['discountFils'] ?? 0) as int,
        promoCode: m['promoCode'] as String?,
        address: Address.fromMap(Map<String, dynamic>.from(m['address'] as Map)),
        deliveryNotes: (m['deliveryNotes'] ?? '') as String,
        paymentMethod: PaymentMethod.values.firstWhere(
          (p) => p.name == m['paymentMethod'],
          orElse: () => PaymentMethod.cash,
        ),
        status: OrderStatus.values.firstWhere(
          (s) => s.name == m['status'],
          orElse: () => OrderStatus.pending,
        ),
        statusHistory: ((m['statusHistory'] as List?) ?? const [])
            .map((e) => StatusEvent.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        estimatedMinutes: (m['estimatedMinutes'] ?? 60) as int,
        cancelReason: m['cancelReason'] as String?,
        reviewed: (m['reviewed'] ?? false) as bool,
        createdAt: AppDate.parse(m['createdAt']),
        updatedAt: AppDate.parse(m['updatedAt']),
      );
}
