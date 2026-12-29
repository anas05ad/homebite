import '../constants/app_config.dart';

/// Money helpers. All amounts are integers in fils (1 JOD = 1000 fils).
class Money {
  Money._();

  static const currency = 'د.أ';

  /// 4500 -> "4.50 د.أ", 4250 -> "4.25 د.أ", 1125 -> "1.125 د.أ".
  static String format(int fils, {bool withCurrency = true}) {
    final value = amount(fils);
    return withCurrency ? '$value $currency' : value;
  }

  static String amount(int fils) {
    final negative = fils < 0;
    final abs = fils.abs();
    final dinars = abs ~/ AppConfig.filsPerDinar;
    final rest = abs % AppConfig.filsPerDinar;
    final String decimals;
    if (rest % 10 == 0) {
      decimals = (rest ~/ 10).toString().padLeft(2, '0');
    } else {
      decimals = rest.toString().padLeft(3, '0');
    }
    return '${negative ? '-' : ''}$dinars.$decimals';
  }

  /// Parses user input such as "4", "4.5", "4.250" or "٤٫٥" into fils.
  /// Returns null for invalid input.
  static int? parse(String input) {
    var s = input.trim();
    if (s.isEmpty) return null;
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < arabic.length; i++) {
      s = s.replaceAll(arabic[i], '$i');
    }
    s = s.replaceAll('٫', '.').replaceAll(',', '.');
    final match = RegExp(r'^(\d{1,5})(?:\.(\d{1,3}))?$').firstMatch(s);
    if (match == null) return null;
    final dinars = int.parse(match.group(1)!);
    final fracRaw = match.group(2) ?? '';
    final frac = fracRaw.isEmpty ? 0 : int.parse(fracRaw.padRight(3, '0'));
    return dinars * AppConfig.filsPerDinar + frac;
  }
}
