import 'package:intl/intl.dart';

class AppDate {
  AppDate._();

  static String time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m ${d.hour < 12 ? 'ص' : 'م'}';
  }

  static String minutesOfDay(int minutes) =>
      time(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));

  static String dayMonth(DateTime d) => DateFormat('d/M/yyyy').format(d);

  static String dateTime(DateTime d) => '${dayMonth(d)} • ${time(d)}';

  static String relative(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'هلأ';
    if (diff.inMinutes < 60) return 'قبل ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'قبل ${diff.inHours} ساعة';
    if (diff.inDays == 1) return 'مبارح';
    if (diff.inDays < 7) return 'قبل ${diff.inDays} أيام';
    return dayMonth(d);
  }

  static const weekdays = {
    DateTime.saturday: 'السبت',
    DateTime.sunday: 'الأحد',
    DateTime.monday: 'الاثنين',
    DateTime.tuesday: 'الثلاثاء',
    DateTime.wednesday: 'الأربعاء',
    DateTime.thursday: 'الخميس',
    DateTime.friday: 'الجمعة',
  };

  static const shortWeekdays = {
    DateTime.saturday: 'سبت',
    DateTime.sunday: 'أحد',
    DateTime.monday: 'اثنين',
    DateTime.tuesday: 'ثلاثاء',
    DateTime.wednesday: 'أربعاء',
    DateTime.thursday: 'خميس',
    DateTime.friday: 'جمعة',
  };

  /// Saturday first, as people in Jordan read the week.
  static const weekOrder = [
    DateTime.saturday,
    DateTime.sunday,
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
  ];

  /// Parses whatever a backend stored: DateTime, ISO string, epoch millis,
  /// or a Firestore Timestamp (anything with a `toDate()` method).
  static DateTime parse(dynamic v, [DateTime? fallback]) {
    if (v == null) return fallback ?? DateTime.now();
    if (v is DateTime) return v;
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String) return DateTime.tryParse(v) ?? (fallback ?? DateTime.now());
    try {
      return (v as dynamic).toDate() as DateTime;
    } catch (_) {
      return fallback ?? DateTime.now();
    }
  }

  static DateTime? parseNullable(dynamic v) => v == null ? null : parse(v);
}
