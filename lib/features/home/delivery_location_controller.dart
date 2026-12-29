import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/jordan_areas.dart';
import '../../core/utils/geo.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';

/// Where the customer wants food delivered. Drives "nearby" sorting,
/// delivery coverage and the address preselected at checkout.
class DeliveryLocation {
  const DeliveryLocation({
    required this.area,
    required this.lat,
    required this.lng,
    this.label,
    this.addressId,
  });

  final String area;
  final double lat;
  final double lng;
  final String? label;
  final String? addressId;

  String get title => label == null ? area : '$label • $area';

  Map<String, dynamic> toMap() =>
      {'area': area, 'lat': lat, 'lng': lng, 'label': label, 'addressId': addressId};

  factory DeliveryLocation.fromMap(Map<String, dynamic> m) => DeliveryLocation(
        area: m['area'] as String,
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
        label: m['label'] as String?,
        addressId: m['addressId'] as String?,
      );

  static DeliveryLocation fromArea(JordanArea a) => DeliveryLocation(area: a.name, lat: a.lat, lng: a.lng);

  static DeliveryLocation fromAddress(Address a) =>
      DeliveryLocation(area: a.area, lat: a.lat, lng: a.lng, label: a.label, addressId: a.id);

  double distanceTo(Business b) => Geo.distanceKm(lat, lng, b.lat, b.lng);
}

class DeliveryLocationController extends Notifier<DeliveryLocation> {
  static const _key = 'delivery_location';

  @override
  DeliveryLocation build() {
    final raw = ref.watch(sharedPrefsProvider).getString(_key);
    if (raw != null) {
      try {
        return DeliveryLocation.fromMap(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    return DeliveryLocation.fromArea(JordanAreas.defaultArea);
  }

  bool get hasChosen => ref.read(sharedPrefsProvider).containsKey(_key);

  Future<void> set(DeliveryLocation location) async {
    state = location;
    await ref.read(sharedPrefsProvider).setString(_key, jsonEncode(location.toMap()));
  }

  Future<void> setArea(JordanArea area) => set(DeliveryLocation.fromArea(area));

  /// Uses GPS and snaps to the nearest supported area.
  Future<JordanArea> useCurrentPosition() async {
    final pos = await ref.read(locationServiceProvider).currentPosition();
    final area = Geo.nearestArea(pos.lat, pos.lng);
    await set(DeliveryLocation(area: area.name, lat: pos.lat, lng: pos.lng, label: 'موقعي الحالي'));
    return area;
  }
}

final deliveryLocationProvider =
    NotifierProvider<DeliveryLocationController, DeliveryLocation>(DeliveryLocationController.new);
