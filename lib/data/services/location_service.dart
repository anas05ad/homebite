import 'package:geolocator/geolocator.dart';

import '../../core/utils/app_exception.dart';

class LocationService {
  const LocationService();

  /// Asks for permission if needed and returns the current position.
  Future<({double lat, double lng})> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const AppException('خدمة الموقع مسكّرة، شغّلها من الإعدادات.', code: 'disabled');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const AppException('ما سمحت بالوصول للموقع، بتقدر تختار منطقتك يدوياً.', code: 'denied');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const AppException('الموقع ممنوع للتطبيق، فعّله من إعدادات الجهاز.', code: 'denied_forever');
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
    ).timeout(const Duration(seconds: 15));
    return (lat: p.latitude, lng: p.longitude);
  }
}
