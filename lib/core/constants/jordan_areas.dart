/// Delivery areas used for discovery, delivery coverage and distance.
class JordanArea {
  const JordanArea(this.name, this.city, this.lat, this.lng);

  final String name;
  final String city;
  final double lat;
  final double lng;

  String get fullName => city == name ? name : '$name، $city';
}

class JordanAreas {
  JordanAreas._();

  static const all = <JordanArea>[
    JordanArea('خلدا', 'عمّان', 31.9946, 35.8410),
    JordanArea('الجبيهة', 'عمّان', 32.0230, 35.8620),
    JordanArea('تلاع العلي', 'عمّان', 32.0050, 35.8630),
    JordanArea('عبدون', 'عمّان', 31.9480, 35.8800),
    JordanArea('الصويفية', 'عمّان', 31.9580, 35.8640),
    JordanArea('دابوق', 'عمّان', 31.9940, 35.8130),
    JordanArea('الرابية', 'عمّان', 31.9800, 35.8650),
    JordanArea('الشميساني', 'عمّان', 31.9730, 35.8990),
    JordanArea('جبل الحسين', 'عمّان', 31.9690, 35.9150),
    JordanArea('شفا بدران', 'عمّان', 32.0500, 35.9000),
    JordanArea('طبربور', 'عمّان', 32.0055, 35.9399),
    JordanArea('ماركا', 'عمّان', 31.9850, 35.9900),
    JordanArea('مرج الحمام', 'عمّان', 31.8930, 35.8350),
    JordanArea('الزرقاء', 'الزرقاء', 32.0700, 36.0900),
    JordanArea('السلط', 'السلط', 32.0390, 35.7270),
    JordanArea('إربد', 'إربد', 32.5560, 35.8500),
  ];

  static const defaultArea = JordanArea('خلدا', 'عمّان', 31.9946, 35.8410);

  static JordanArea? byName(String name) {
    for (final a in all) {
      if (a.name == name) return a;
    }
    return null;
  }

  static List<String> get names => all.map((a) => a.name).toList();
}
