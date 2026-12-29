class Routes {
  Routes._();

  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const location = '/location';
  static const login = '/login';
  static const otp = '/otp';
  static const completeProfile = '/complete-profile';

  // Bottom navigation tabs.
  static const home = '/home';
  static const discover = '/discover';
  static const orders = '/orders';
  static const favorites = '/favorites';
  static const account = '/account';

  static const cart = '/cart';
  static const checkout = '/checkout';
  static const notifications = '/notifications';
  static const addresses = '/addresses';
  static const addressForm = '/addresses/edit';
  static const editProfile = '/profile/edit';
  static const help = '/help';
  static const about = '/about';

  static const seller = '/seller';
  static const sellerRegister = '/seller/register';
  static const admin = '/admin';

  static String business(String id) => '/business/$id';
  static String product(String id) => '/product/$id';
  static String order(String id) => '/order/$id';
  static String orderSuccess(String id) => '/order-success/$id';
  static String sellerOrder(String id) => '/seller/order/$id';
  static String sellerProduct([String? id]) => id == null ? '/seller/product' : '/seller/product?id=$id';
  static String editAddress([String? id]) => id == null ? addressForm : '$addressForm?id=$id';
  static String discoverCategory(String categoryId) => '$discover?category=$categoryId';
  static String loginFrom(String from) => '$login?from=${Uri.encodeComponent(from)}';

  /// Routes that need a signed-in user (business rule 3: browsing is open,
  /// checkout and personal data are not).
  static const _protected = [
    checkout,
    '/order',
    notifications,
    addresses,
    editProfile,
    seller,
    admin,
  ];

  static bool isProtected(String path) => _protected.any((p) => path == p || path.startsWith('$p/') || path.startsWith('$p-'));
}
