import 'dart:math' as math;

import '../constants/jordan_areas.dart';

class Geo {
  Geo._();

  static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = _rad(lat2 - lat1);
    final dLng = _rad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.sin(dLng / 2) * math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _rad(double d) => d * math.pi / 180;

  static JordanArea nearestArea(double lat, double lng) {
    var best = JordanAreas.defaultArea;
    var bestD = double.infinity;
    for (final a in JordanAreas.all) {
      final d = distanceKm(lat, lng, a.lat, a.lng);
      if (d < bestD) {
        bestD = d;
        best = a;
      }
    }
    return best;
  }

  static String formatKm(double km) {
    if (km < 0.3) return 'قريب منك';
    if (km < 1) return '${(km * 1000).round()} م';
    return '${km.toStringAsFixed(km < 10 ? 1 : 0)} كم';
  }

  /// Rough delivery time in minutes for a home kitchen.
  static int travelMinutes(double km) => (8 + km * 2.6).round();
}
