import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../features/admin/admin_screen.dart';
import '../../features/authentication/complete_profile_screen.dart';
import '../../features/authentication/login_screen.dart';
import '../../features/authentication/otp_screen.dart';
import '../../features/businesses/business_screen.dart';
import '../../features/cart/cart_screen.dart';
import '../../features/checkout/checkout_screen.dart';
import '../../features/checkout/order_success_screen.dart';
import '../../features/favorites/favorites_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/home/main_shell.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/location_permission_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/onboarding/splash_screen.dart';
import '../../features/orders/order_tracking_screen.dart';
import '../../features/orders/orders_screen.dart';
import '../../features/products/product_screen.dart';
import '../../features/profile/account_screen.dart';
import '../../features/profile/address_form_screen.dart';
import '../../features/profile/addresses_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/info_screens.dart';
import '../../features/search/discover_screen.dart';
import '../../features/seller/product_editor_screen.dart';
import '../../features/seller/seller_gate_screen.dart';
import '../../features/seller/seller_order_details_screen.dart';
import '../../features/seller/seller_register_screen.dart';
import 'routes.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (prev, next) => refresh.value++);
  ref.onDispose(refresh.dispose);

  Future<String?> redirect(BuildContext context, GoRouterState state) async {
    final path = state.matchedLocation;
    if (path == Routes.splash) return null;

    // On a cold start (or a deep link) wait for the saved session before
    // deciding, so signed-in users aren't bounced to the login screen.
    AppUser? user;
    try {
      user = await ref.read(authStateProvider.future).timeout(const Duration(seconds: 8));
    } catch (_) {
      user = ref.read(currentUserProvider);
    }
    final from = state.uri.queryParameters['from'];
    final isAuthPage = path == Routes.login || path == Routes.otp;

    if (user == null) {
      if (Routes.isProtected(path)) return Routes.loginFrom(state.uri.toString());
      if (path == Routes.completeProfile) return Routes.home;
      return null;
    }
    if (!user.hasProfile && path != Routes.completeProfile) {
      final target = isAuthPage ? (from ?? Routes.home) : state.uri.toString();
      return '${Routes.completeProfile}?from=${Uri.encodeComponent(target)}';
    }
    if (isAuthPage) return from ?? Routes.home;
    if (path == Routes.completeProfile && user.hasProfile) return from ?? Routes.home;
    if (path.startsWith(Routes.admin) && !user.isAdmin) return Routes.home;
    return null;
  }

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: redirect,
    routes: [
      GoRoute(path: Routes.splash, builder: (c, s) => const SplashScreen()),
      GoRoute(path: Routes.onboarding, builder: (c, s) => const OnboardingScreen()),
      GoRoute(path: Routes.location, builder: (c, s) => const LocationPermissionScreen()),
      GoRoute(
        path: Routes.login,
        builder: (c, s) => LoginScreen(from: s.uri.queryParameters['from']),
      ),
      GoRoute(
        path: Routes.otp,
        builder: (c, s) => OtpScreen(
          phone: s.uri.queryParameters['phone'] ?? '',
          verificationId: s.uri.queryParameters['vid'] ?? '',
          from: s.uri.queryParameters['from'],
        ),
      ),
      GoRoute(
        path: Routes.completeProfile,
        builder: (c, s) => CompleteProfileScreen(from: s.uri.queryParameters['from']),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.home, builder: (c, s) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.discover,
              builder: (c, s) => DiscoverScreen(
                categoryId: s.uri.queryParameters['category'],
                query: s.uri.queryParameters['q'],
                focusSearch: s.uri.queryParameters['focus'] == '1',
                showKitchens: s.uri.queryParameters['tab'] == 'kitchens',
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.orders, builder: (c, s) => const OrdersScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.favorites, builder: (c, s) => const FavoritesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.account, builder: (c, s) => const AccountScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/business/:id',
        builder: (c, s) => BusinessScreen(businessId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/product/:id',
        builder: (c, s) => ProductScreen(productId: s.pathParameters['id']!),
      ),
      GoRoute(path: Routes.cart, builder: (c, s) => const CartScreen()),
      GoRoute(path: Routes.checkout, builder: (c, s) => const CheckoutScreen()),
      GoRoute(
        path: '/order-success/:id',
        builder: (c, s) => OrderSuccessScreen(orderId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/order/:id',
        builder: (c, s) => OrderTrackingScreen(orderId: s.pathParameters['id']!),
      ),
      GoRoute(path: Routes.notifications, builder: (c, s) => const NotificationsScreen()),
      GoRoute(path: Routes.addresses, builder: (c, s) => const AddressesScreen()),
      GoRoute(
        path: Routes.addressForm,
        builder: (c, s) => AddressFormScreen(addressId: s.uri.queryParameters['id']),
      ),
      GoRoute(path: Routes.editProfile, builder: (c, s) => const EditProfileScreen()),
      GoRoute(path: Routes.help, builder: (c, s) => const HelpScreen()),
      GoRoute(path: Routes.about, builder: (c, s) => const AboutScreen()),
      GoRoute(path: Routes.seller, builder: (c, s) => const SellerGateScreen()),
      GoRoute(path: Routes.sellerRegister, builder: (c, s) => const SellerRegisterScreen()),
      GoRoute(
        path: '/seller/product',
        builder: (c, s) => ProductEditorScreen(productId: s.uri.queryParameters['id']),
      ),
      GoRoute(
        path: '/seller/order/:id',
        builder: (c, s) => SellerOrderDetailsScreen(orderId: s.pathParameters['id']!),
      ),
      GoRoute(path: Routes.admin, builder: (c, s) => const AdminScreen()),
    ],
    errorBuilder: (c, s) => const _NotFound(),
  );
});

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off_rounded, size: 56),
              const SizedBox(height: 12),
              const Text('الصفحة مش موجودة'),
              TextButton(onPressed: () => context.go(Routes.home), child: const Text('رجوع للرئيسية')),
            ],
          ),
        ),
      );
}
