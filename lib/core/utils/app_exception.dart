/// An error whose [message] is safe and friendly to show to the user.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;

  static String messageOf(Object error) {
    if (error is AppException) return error.message;
    return 'صار في مشكلة، جرّب كمان مرة.';
  }
}
