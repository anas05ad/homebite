import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/providers.dart';
import 'seller_analytics_tab.dart';
import 'seller_orders_tab.dart';
import 'seller_products_tab.dart';
import 'seller_providers.dart';
import 'seller_store_tab.dart';

/// Seller mode. Kept deliberately simple: four big tabs and one switch.
class SellerDashboardScreen extends ConsumerStatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  ConsumerState<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends ConsumerState<SellerDashboardScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final business = ref.watch(myBusinessProvider).value;
    final newOrders = ref.watch(sellerNewOrdersCountProvider);
    if (business == null) return const Scaffold(body: LoadingView());

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'رجوع لوضع الزبون',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.account),
        ),
        title: Column(
          children: [
            Text(business.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(
              business.isAcceptingOrders ? 'بستقبل طلبات' : 'الطلبات موقفة',
              style: TextStyle(
                fontSize: 12,
                color: business.isAcceptingOrders ? AppColors.success : AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          Switch(
            value: business.isAcceptingOrders,
            onChanged: (v) async {
              try {
                await ref.read(sellerRepositoryProvider).setAcceptingOrders(business.id, v);
                if (context.mounted) {
                  showAppSnack(context, v ? 'رجعت تستقبل طلبات 👌' : 'وقفنا الطلبات الجديدة مؤقتاً');
                }
              } catch (e) {
                if (context.mounted) showErrorSnack(context, e);
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: const [SellerOrdersTab(), SellerProductsTab(), SellerAnalyticsTab(), SellerStoreTab()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: Badge2(count: newOrders, child: const Icon(Icons.receipt_long_outlined)),
            selectedIcon: Badge2(count: newOrders, child: const Icon(Icons.receipt_long_rounded)),
            label: 'الطلبات',
          ),
          const NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu_rounded),
            label: 'منتجاتي',
          ),
          const NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'الأرقام',
          ),
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'مطبخي',
          ),
        ],
      ),
    );
  }
}
