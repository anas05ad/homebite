import '../../core/utils/date_format.dart';

enum BusinessStatus { pending, approved, rejected, suspended }

extension BusinessStatusX on BusinessStatus {
  String get label => switch (this) {
        BusinessStatus.pending => 'قيد المراجعة',
        BusinessStatus.approved => 'مفعّل',
        BusinessStatus.rejected => 'مرفوض',
        BusinessStatus.suspended => 'موقوف',
      };
}

/// Opening hours for one weekday. Minutes are counted from midnight.
class DayHours {
  const DayHours({
    required this.weekday,
    this.isOpen = true,
    this.openMinute = 10 * 60,
    this.closeMinute = 22 * 60,
  });

  final int weekday; // DateTime.monday ... DateTime.sunday
  final bool isOpen;
  final int openMinute;
  final int closeMinute;

  bool contains(int minuteOfDay) =>
      isOpen && minuteOfDay >= openMinute && minuteOfDay < closeMinute;

  DayHours copyWith({bool? isOpen, int? openMinute, int? closeMinute}) => DayHours(
        weekday: weekday,
        isOpen: isOpen ?? this.isOpen,
        openMinute: openMinute ?? this.openMinute,
        closeMinute: closeMinute ?? this.closeMinute,
      );

  Map<String, dynamic> toMap() => {
        'weekday': weekday,
        'isOpen': isOpen,
        'open': openMinute,
        'close': closeMinute,
      };

  factory DayHours.fromMap(Map<String, dynamic> m) => DayHours(
        weekday: m['weekday'] as int,
        isOpen: (m['isOpen'] ?? true) as bool,
        openMinute: (m['open'] ?? 600) as int,
        closeMinute: (m['close'] ?? 1320) as int,
      );

  static List<DayHours> standard({int open = 10 * 60, int close = 23 * 60}) => [
        for (final d in AppDate.weekOrder)
          DayHours(
            weekday: d,
            openMinute: d == DateTime.friday ? 13 * 60 : open,
            closeMinute: close,
          ),
      ];
}

class Business {
  const Business({
    required this.id,
    required this.ownerId,
    required this.name,
    this.tagline = '',
    this.description = '',
    required this.logo,
    required this.cover,
    this.categoryIds = const [],
    this.cuisineTags = const [],
    required this.area,
    required this.lat,
    required this.lng,
    this.deliveryAreas = const [],
    this.prepMinutes = 45,
    this.minOrderFils = 3000,
    this.deliveryFeeFils,
    this.rating = 0,
    this.reviewCount = 0,
    this.ordersCount = 0,
    this.phone = '',
    this.isAcceptingOrders = true,
    this.status = BusinessStatus.pending,
    this.rejectionReason,
    this.verificationDocs = const [],
    this.hours = const [],
    required this.createdAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String tagline;
  final String description;
  final String logo;
  final String cover;
  final List<String> categoryIds;
  final List<String> cuisineTags;
  final String area;
  final double lat;
  final double lng;
  final List<String> deliveryAreas;
  final int prepMinutes;
  final int minOrderFils;

  /// Null means the platform default delivery fee applies.
  final int? deliveryFeeFils;
  final double rating;
  final int reviewCount;
  final int ordersCount;
  final String phone;
  final bool isAcceptingOrders;
  final BusinessStatus status;
  final String? rejectionReason;
  final List<String> verificationDocs;
  final List<DayHours> hours;
  final DateTime createdAt;

  bool get isApproved => status == BusinessStatus.approved;

  /// Customers can only order when the kitchen is approved and has not
  /// paused orders (business rule 6).
  bool get canReceiveOrders => isApproved && isAcceptingOrders;

  DayHours? hoursFor(int weekday) {
    for (final h in hours) {
      if (h.weekday == weekday) return h;
    }
    return null;
  }

  bool isOpenAt(DateTime t) {
    if (hours.isEmpty) return true;
    final today = hoursFor(t.weekday);
    return today?.contains(t.hour * 60 + t.minute) ?? false;
  }

  bool get isOpenNow => isOpenAt(DateTime.now());

  bool deliversTo(String area) => deliveryAreas.isEmpty || deliveryAreas.contains(area) || this.area == area;

  Business copyWith({
    String? name,
    String? tagline,
    String? description,
    String? logo,
    String? cover,
    List<String>? categoryIds,
    List<String>? cuisineTags,
    String? area,
    double? lat,
    double? lng,
    List<String>? deliveryAreas,
    int? prepMinutes,
    int? minOrderFils,
    int? deliveryFeeFils,
    bool clearDeliveryFee = false,
    double? rating,
    int? reviewCount,
    int? ordersCount,
    String? phone,
    bool? isAcceptingOrders,
    BusinessStatus? status,
    String? rejectionReason,
    bool clearRejection = false,
    List<String>? verificationDocs,
    List<DayHours>? hours,
  }) =>
      Business(
        id: id,
        ownerId: ownerId,
        name: name ?? this.name,
        tagline: tagline ?? this.tagline,
        description: description ?? this.description,
        logo: logo ?? this.logo,
        cover: cover ?? this.cover,
        categoryIds: categoryIds ?? this.categoryIds,
        cuisineTags: cuisineTags ?? this.cuisineTags,
        area: area ?? this.area,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        deliveryAreas: deliveryAreas ?? this.deliveryAreas,
        prepMinutes: prepMinutes ?? this.prepMinutes,
        minOrderFils: minOrderFils ?? this.minOrderFils,
        deliveryFeeFils: clearDeliveryFee ? null : (deliveryFeeFils ?? this.deliveryFeeFils),
        rating: rating ?? this.rating,
        reviewCount: reviewCount ?? this.reviewCount,
        ordersCount: ordersCount ?? this.ordersCount,
        phone: phone ?? this.phone,
        isAcceptingOrders: isAcceptingOrders ?? this.isAcceptingOrders,
        status: status ?? this.status,
        rejectionReason: clearRejection ? null : (rejectionReason ?? this.rejectionReason),
        verificationDocs: verificationDocs ?? this.verificationDocs,
        hours: hours ?? this.hours,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'ownerId': ownerId,
        'name': name,
        'tagline': tagline,
        'description': description,
        'logo': logo,
        'cover': cover,
        'categoryIds': categoryIds,
        'cuisineTags': cuisineTags,
        'area': area,
        'lat': lat,
        'lng': lng,
        'deliveryAreas': deliveryAreas,
        'prepMinutes': prepMinutes,
        'minOrderFils': minOrderFils,
        'deliveryFeeFils': deliveryFeeFils,
        'rating': rating,
        'reviewCount': reviewCount,
        'ordersCount': ordersCount,
        'phone': phone,
        'isAcceptingOrders': isAcceptingOrders,
        'status': status.name,
        'rejectionReason': rejectionReason,
        'verificationDocs': verificationDocs,
        'hours': hours.map((h) => h.toMap()).toList(),
        'createdAt': createdAt,
      };

  factory Business.fromMap(Map<String, dynamic> m) => Business(
        id: m['id'] as String,
        ownerId: m['ownerId'] as String,
        name: (m['name'] ?? '') as String,
        tagline: (m['tagline'] ?? '') as String,
        description: (m['description'] ?? '') as String,
        logo: (m['logo'] ?? '') as String,
        cover: (m['cover'] ?? '') as String,
        categoryIds: List<String>.from((m['categoryIds'] as List?) ?? const []),
        cuisineTags: List<String>.from((m['cuisineTags'] as List?) ?? const []),
        area: (m['area'] ?? '') as String,
        lat: (m['lat'] as num?)?.toDouble() ?? 0,
        lng: (m['lng'] as num?)?.toDouble() ?? 0,
        deliveryAreas: List<String>.from((m['deliveryAreas'] as List?) ?? const []),
        prepMinutes: (m['prepMinutes'] ?? 45) as int,
        minOrderFils: (m['minOrderFils'] ?? 0) as int,
        deliveryFeeFils: m['deliveryFeeFils'] as int?,
        rating: (m['rating'] as num?)?.toDouble() ?? 0,
        reviewCount: (m['reviewCount'] ?? 0) as int,
        ordersCount: (m['ordersCount'] ?? 0) as int,
        phone: (m['phone'] ?? '') as String,
        isAcceptingOrders: (m['isAcceptingOrders'] ?? true) as bool,
        status: BusinessStatus.values.firstWhere(
          (s) => s.name == m['status'],
          orElse: () => BusinessStatus.pending,
        ),
        rejectionReason: m['rejectionReason'] as String?,
        verificationDocs: List<String>.from((m['verificationDocs'] as List?) ?? const []),
        hours: ((m['hours'] as List?) ?? const [])
            .map((h) => DayHours.fromMap(Map<String, dynamic>.from(h as Map)))
            .toList(),
        createdAt: AppDate.parse(m['createdAt']),
      );
}
