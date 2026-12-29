class Validators {
  Validators._();

  /// Normalizes a Jordanian mobile number to E.164 (+9627XXXXXXXX).
  /// Accepts 07XXXXXXXX, 7XXXXXXXX, 9627XXXXXXXX, +9627XXXXXXXX and 009627...
  /// Returns null if it's not a valid Jordanian mobile number.
  static String? normalizeJordanPhone(String input) {
    var s = input.replaceAll(RegExp(r'[\s\-()]'), '');
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < arabic.length; i++) {
      s = s.replaceAll(arabic[i], '$i');
    }
    if (s.startsWith('00962')) s = s.substring(5);
    if (s.startsWith('+962')) s = s.substring(4);
    if (s.startsWith('962')) s = s.substring(3);
    if (s.startsWith('0')) s = s.substring(1);
    if (!RegExp(r'^7[789]\d{7}$').hasMatch(s)) return null;
    return '+962$s';
  }

  /// +962791234567 -> 0791234567
  static String localPhone(String e164) =>
      e164.startsWith('+962') ? '0${e164.substring(4)}' : e164;

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'اكتب رقم موبايلك';
    if (normalizeJordanPhone(v) == null) {
      return 'الرقم لازم يكون أردني ويبلش بـ 077 أو 078 أو 079';
    }
    return null;
  }

  static String? requiredField(String? v, [String message = 'هاد الحقل مطلوب']) =>
      (v == null || v.trim().isEmpty) ? message : null;

  static String? name(String? v) {
    if (v == null || v.trim().length < 2) return 'اكتب اسمك الكامل';
    return null;
  }

  static String? optionalEmail(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final ok = RegExp(r'^[\w.+\-]+@[\w\-]+\.[\w.\-]+$').hasMatch(v.trim());
    return ok ? null : 'الإيميل مش مزبوط';
  }
}
