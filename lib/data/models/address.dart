class Address {
  const Address({
    required this.id,
    required this.label,
    required this.area,
    required this.street,
    this.building = '',
    this.floor = '',
    this.details = '',
    required this.lat,
    required this.lng,
  });

  final String id;
  final String label; // البيت، الشغل ...
  final String area;
  final String street;
  final String building;
  final String floor;
  final String details;
  final double lat;
  final double lng;

  String get summary {
    final parts = <String>[
      area,
      street,
      if (building.isNotEmpty) 'عمارة $building',
      if (floor.isNotEmpty) 'طابق $floor',
    ];
    return parts.where((p) => p.trim().isNotEmpty).join('، ');
  }

  Address copyWith({
    String? id,
    String? label,
    String? area,
    String? street,
    String? building,
    String? floor,
    String? details,
    double? lat,
    double? lng,
  }) =>
      Address(
        id: id ?? this.id,
        label: label ?? this.label,
        area: area ?? this.area,
        street: street ?? this.street,
        building: building ?? this.building,
        floor: floor ?? this.floor,
        details: details ?? this.details,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'area': area,
        'street': street,
        'building': building,
        'floor': floor,
        'details': details,
        'lat': lat,
        'lng': lng,
      };

  factory Address.fromMap(Map<String, dynamic> m) => Address(
        id: m['id'] as String,
        label: (m['label'] ?? '') as String,
        area: (m['area'] ?? '') as String,
        street: (m['street'] ?? '') as String,
        building: (m['building'] ?? '') as String,
        floor: (m['floor'] ?? '') as String,
        details: (m['details'] ?? '') as String,
        lat: (m['lat'] as num?)?.toDouble() ?? 0,
        lng: (m['lng'] as num?)?.toDouble() ?? 0,
      );
}
