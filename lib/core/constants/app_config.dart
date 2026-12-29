/// Global app configuration.
///
/// HomeBite runs fully on an in-memory + on-device mock backend by default,
/// so it works without any Firebase project. When you add your Firebase
/// config files (see README.md) switch [backend] to [BackendMode.firebase].
enum BackendMode { mock, firebase }

class AppConfig {
  AppConfig._();

  static const appName = 'هوم بايت';
  static const appNameLatin = 'HomeBite';
  static const tagline = 'أكل بيتي معمول بمحبة، من أهل البلد لأهل البلد.';

  /// Change to [BackendMode.firebase] after running `flutterfire configure`.
  static const BackendMode backend = BackendMode.mock;

  /// In mock mode every OTP is accepted only if it equals this code.
  static const mockOtpCode = '123456';

  /// Demo accounts that exist in the mock database.
  static const demoAdminPhone = '0790000000';
  static const demoSellerPhone = '0791111111';

  /// In mock mode, orders sent to the seeded demo kitchens move through the
  /// statuses automatically so the live tracking screen can be tried
  /// without logging in as the seller.
  static const simulateSellersInMock = true;

  static const supportPhone = '+962790000000';
  static const supportWhatsapp = '962790000000';
  static const supportEmail = 'support@homebite.jo';

  /// Currency is stored everywhere as fils (1 JOD = 1000 fils) to avoid
  /// floating point rounding errors.
  static const filsPerDinar = 1000;
}
