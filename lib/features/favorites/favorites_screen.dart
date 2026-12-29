import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../businesses/widgets/business_cards.dart';
import '../products/widgets/product_cards.dart';
import 'favorites_controller.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('المفضلة')),
        body: EmptyState(
          icon: Icons.favorite_border_rounded,
          title: 'احفظ اللي بتحبه',
          message: 'سجّل دخولك عشان تحفظ مطابخك وأكلاتك المفضلة وترجعلها بسرعة.',
          actionLabel: 'تسجيل الدخول',
          onAction: () => context.push(Routes.loginFrom(Routes.favorites)),
        ),
      );
    }
    final businesses = ref.watch(favoriteBusinessesProvider);
    final products = ref.watch(favoriteProductsProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('المفضلة'),
          bottom: TabBar(tabs: [
            Tab(text: 'المطابخ (${businesses.length})'),
            Tab(text: 'الأكلات (${products.length})'),
          ]),
        ),
        body: TabBarView(
          children: [
            businesses.isEmpty
                ? EmptyState(
                    icon: Icons.storefront_outlined,
                    title: 'ما في مطابخ مفضلة',
                    message: 'اضغط على ♡ بصفحة أي مطبخ عشان تحفظه هون.',
                    actionLabel: 'تصفّح المطابخ',
                    onAction: () => context.go(Routes.home),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    itemCount: businesses.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => BusinessTile(businesses[i]),
                  ),
            products.isEmpty
                ? const EmptyState(
                    icon: Icons.restaurant_outlined,
                    title: 'ما في أكلات مفضلة',
                    message: 'احفظ الأكلات اللي بتحبها عشان تطلبها بكبسة.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (_, i) => ProductTile(products[i], showBusiness: true),
                  ),
          ],
        ),
      ),
    );
  }
}
