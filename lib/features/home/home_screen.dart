import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_config.dart';
import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../businesses/widgets/business_cards.dart';
import '../cart/cart_controller.dart';
import '../orders/order_providers.dart';
import '../products/recently_viewed_controller.dart';
import '../products/widgets/product_cards.dart';
import 'delivery_location_controller.dart';
import 'home_providers.dart';
import 'widgets/area_picker_sheet.dart';
import 'widgets/promo_carousel.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businesses = ref.watch(businessesProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final promotions = ref.watch(promotionsProvider).value ?? const [];
    final featured = ref.watch(featuredBusinessesProvider);
    final popular = ref.watch(popularDishesProvider);
    final nearby = ref.watch(nearbyBusinessesProvider);
    final best = ref.watch(bestSellersProvider);
    final recent = ref.watch(recentlyViewedProductsProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(businessesProvider);
          ref.invalidate(productsProvider);
          await Future<void>.delayed(const Duration(milliseconds: 600));
        },
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: _Header()),
            if (businesses.isLoading && !businesses.hasValue)
              const SliverToBoxAdapter(child: _HomeSkeleton())
            else if (businesses.hasError && !businesses.hasValue)
              SliverFillRemaining(
                child: ErrorView(error: businesses.error!, onRetry: () => ref.invalidate(businessesProvider)),
              )
            else ...[
              const SliverToBoxAdapter(child: _ActiveOrderBanner()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: PromoCarousel(promotions: promotions),
                ),
              ),
              SliverToBoxAdapter(
                child: SectionHeader('شو بتشتهي؟', actionLabel: 'الكل', onAction: () => context.go(Routes.discover)),
              ),
              SliverToBoxAdapter(child: _Categories(categories)),
              if (featured.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: SectionHeader('مطابخ بيتية مميزة', subtitle: 'الأعلى تقييماً بمنطقتك',
                      actionLabel: 'الكل', onAction: () => context.go('${Routes.discover}?tab=kitchens')),
                ),
                SliverToBoxAdapter(
                  child: _HList(
                    height: 286,
                    children: [for (final b in featured) BusinessCard(b)],
                  ),
                ),
              ],
              if (popular.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SectionHeader('أطباق بيتية مشهورة', subtitle: 'الناس بتحبها كتير')),
                SliverToBoxAdapter(
                  child: _HList(height: 262, children: [for (final p in popular) ProductCard(p)]),
                ),
              ],
              if (nearby.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SectionHeader('قريبين منك')),
                SliverList.separated(
                  itemCount: nearby.take(4).length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
                    child: BusinessTile(nearby[i]),
                  ),
                ),
              ],
              if (best.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SectionHeader('الأكثر مبيعاً')),
                SliverToBoxAdapter(
                  child: _HList(height: 262, children: [for (final p in best) ProductCard(p)]),
                ),
              ],
              if (promotions.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SectionHeader('عروض خاصة')),
                SliverToBoxAdapter(
                  child: _HList(height: 84, children: [for (final p in promotions) OfferTicket(p)]),
                ),
              ],
              if (recent.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SectionHeader('شفتها مؤخراً')),
                SliverToBoxAdapter(
                  child: _HList(height: 262, children: [for (final p in recent) ProductCard(p)]),
                ),
              ],
              const SliverToBoxAdapter(child: _Footer()),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = ref.watch(deliveryLocationProvider);
    final user = ref.watch(currentUserProvider);
    final cartCount = ref.watch(cartProvider.select((c) => c.count));
    final unread = ref.watch(unreadNotificationsProvider);

    Widget iconBtn(IconData icon, int badge, VoidCallback onTap) => Badge2(
          count: badge,
          child: Material(
            color: Colors.white.withValues(alpha: 0.2),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Padding(padding: const EdgeInsets.all(9), child: Icon(icon, color: Colors.white, size: 23)),
            ),
          ),
        );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.primary, Color(0xFFF08F4E)]),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => showAreaPicker(context, ref),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('التوصيل إلى',
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5)),
                            Row(
                              children: [
                                const Icon(Icons.location_on_rounded, color: Colors.white, size: 18),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    loc.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16.5),
                                  ),
                                ),
                                const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  iconBtn(Icons.notifications_none_rounded, unread, () {
                    context.push(user == null ? Routes.loginFrom(Routes.notifications) : Routes.notifications);
                  }),
                  const SizedBox(width: 8),
                  iconBtn(Icons.shopping_bag_outlined, cartCount, () => context.push(Routes.cart)),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                user?.hasProfile == true ? 'يا هلا ${user!.firstName}! نفسك بأكلة بيتية طيبة؟' : 'نفسك بأكلة بيتية طيبة؟',
                style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => context.go('${Routes.discover}?focus=1'),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded, color: AppColors.primary),
                        SizedBox(width: 10),
                        Text('شو نفسك تاكل اليوم؟', style: TextStyle(color: AppColors.textHint, fontSize: 15)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveOrderBanner extends ConsumerWidget {
  const _ActiveOrderBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = (ref.watch(myOrdersProvider).value ?? const []).where((o) => o.status.isActive).toList();
    if (active.isEmpty) return const SizedBox.shrink();
    final o = active.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, 0),
      child: SoftCard(
        color: AppColors.successSoft,
        padding: const EdgeInsets.all(14),
        onTap: () => context.push(Routes.order(o.id)),
        child: Row(
          children: [
            const Icon(Icons.delivery_dining_rounded, color: AppColors.success, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('طلبك من ${o.businessName}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(o.status.label, style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const Text('تابع', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w800)),
            const Icon(Icons.chevron_left_rounded, color: AppColors.success),
          ],
        ),
      ),
    );
  }
}

class _Categories extends StatelessWidget {
  const _Categories(this.categories);
  final List<FoodCategory> categories;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final c = categories[i];
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.go(Routes.discoverCategory(c.id)),
            child: SizedBox(
              width: 76,
              child: Column(
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primarySoft, width: 2.5),
                    ),
                    child: ClipOval(child: AppImage(c.image, width: 66, height: 66)),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    c.name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.2),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HList extends StatelessWidget {
  const _HList({required this.height, required this.children});
  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 2, AppSpacing.page, 12),
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) => children[i],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 36, 32, 40),
      child: Column(
        children: [
          const Icon(Icons.favorite_rounded, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(
            AppConfig.tagline,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(height: 160, radius: 22),
          SizedBox(height: 24),
          SkeletonBox(width: 140, height: 20),
          SizedBox(height: 14),
          Row(children: [
            SkeletonBox(width: 70, height: 70, radius: 35),
            SizedBox(width: 14),
            SkeletonBox(width: 70, height: 70, radius: 35),
            SizedBox(width: 14),
            SkeletonBox(width: 70, height: 70, radius: 35),
          ]),
          SizedBox(height: 24),
          SkeletonBox(height: 220, radius: 18),
        ],
      ),
    );
  }
}
