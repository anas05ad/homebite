import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/geo.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/services/order_pricing.dart';
import '../cart/cart_bar.dart';
import '../favorites/favorite_button.dart';
import '../home/delivery_location_controller.dart';
import '../products/widgets/product_cards.dart';
import 'widgets/business_cards.dart';
import 'widgets/review_list.dart';

class BusinessScreen extends ConsumerWidget {
  const BusinessScreen({super.key, required this.businessId});
  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(businessProvider(businessId));
    return Scaffold(
      body: business.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(businessProvider(businessId))),
        data: (b) {
          final user = ref.watch(currentUserProvider);
          final visible = b != null && (b.isApproved || b.ownerId == user?.id || (user?.isAdmin ?? false));
          if (!visible) {
            return Scaffold(
              appBar: AppBar(),
              body: const EmptyState(icon: Icons.storefront_outlined, title: 'هاد المطبخ مش متاح حالياً'),
            );
          }
          return _BusinessBody(business: b);
        },
      ),
      bottomNavigationBar: CartBar(onlyForBusinessId: businessId),
    );
  }
}

class _BusinessBody extends ConsumerWidget {
  const _BusinessBody({required this.business});
  final Business business;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = business;
    final t = Theme.of(context).textTheme;
    final products = ref.watch(businessProductsProvider(b.id)).value ?? const [];
    final reviews = ref.watch(businessReviewsProvider(b.id)).value ?? const [];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final loc = ref.watch(deliveryLocationProvider);
    final settings = ref.watch(settingsProvider).value ?? const PlatformSettings();
    final fee = OrderPricing.deliveryFee(b, settings, 0);
    final km = loc.distanceTo(b);

    // Group the menu by category, available items first.
    final visibleProducts = products.where((p) => p.isAvailable).toList()
      ..sort((a, c) => a.canOrder == c.canOrder ? c.soldCount.compareTo(a.soldCount) : (a.canOrder ? -1 : 1));
    final groups = <FoodCategory, List<Product>>{};
    for (final c in categories) {
      final items = visibleProducts.where((p) => p.categoryId == c.id).toList();
      if (items.isNotEmpty) groups[c] = items;
    }

    return DefaultTabController(
      length: 3,
      child: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            pinned: true,
            expandedHeight: 230,
            backgroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.all(6),
              child: CircleAvatar(
                backgroundColor: Colors.white,
                child: BackButton(color: AppColors.text, onPressed: () => context.pop()),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(6),
                child: FavoriteButton.business(b.id, onImage: true),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: Stack(
                fit: StackFit.expand,
                children: [
                  AppImage(b.cover),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.black.withValues(alpha: 0.25), Colors.black.withValues(alpha: 0.55)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 16, AppSpacing.page, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppImage(b.logo, width: 64, height: 64, radius: BorderRadius.circular(18)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.name, style: t.titleLarge),
                            Text('${b.tagline} • ${b.area}', style: t.bodySmall),
                            const SizedBox(height: 4),
                            RatingBadge(b.rating, count: b.reviewCount),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (!b.canReceiveOrders)
                    const _Notice(
                      icon: Icons.pause_circle_outline_rounded,
                      color: AppColors.error,
                      background: AppColors.errorSoft,
                      text: 'المطبخ موقف استقبال الطلبات مؤقتاً. بتقدر تتصفح المنيو وتحفظه بالمفضلة.',
                    )
                  else if (!b.isOpenNow)
                    const _Notice(
                      icon: Icons.nights_stay_outlined,
                      color: AppColors.warning,
                      background: AppColors.warningSoft,
                      text: 'المطبخ خارج ساعات العمل هلأ. اطلب هلأ وطلبك بتحضّر أول ما يفتحوا.',
                    ),
                  if (!b.deliversTo(loc.area))
                    _Notice(
                      icon: Icons.wrong_location_outlined,
                      color: AppColors.info,
                      background: AppColors.infoSoft,
                      text: 'هاد المطبخ ما بوصّل لـ ${loc.area}. بتقدر تختار عنوان ثاني وقت الدفع.',
                    ),
                  Row(
                    children: [
                      _Stat(icon: Icons.schedule_rounded, label: 'التحضير', value: prepRange(b.prepMinutes)),
                      _Stat(
                        icon: Icons.delivery_dining_rounded,
                        label: 'التوصيل',
                        value: fee == 0 ? 'مجاني' : Money.format(fee),
                      ),
                      _Stat(icon: Icons.shopping_basket_outlined, label: 'أقل طلب', value: Money.format(b.minOrderFils)),
                      _Stat(icon: Icons.place_outlined, label: 'المسافة', value: Geo.formatKm(km)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabsHeader(
              TabBar(tabs: [
                const Tab(text: 'المنيو'),
                Tab(text: 'التقييمات (${b.reviewCount})'),
                const Tab(text: 'معلومات'),
              ]),
            ),
          ),
        ],
        body: TabBarView(
          children: [
            // Menu
            groups.isEmpty
                ? const EmptyState(icon: Icons.restaurant_menu_rounded, title: 'المنيو فاضي حالياً')
                : ListView(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.page, 8, AppSpacing.page, 30),
                    children: [
                      for (final entry in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 14, bottom: 2),
                          child: Text(entry.key.name, style: t.titleMedium),
                        ),
                        for (final p in entry.value) ...[ProductTile(p), const Divider()],
                      ],
                    ],
                  ),
            // Reviews
            ReviewList(reviews: reviews, rating: b.rating, count: b.reviewCount),
            // Info
            ListView(
              padding: const EdgeInsets.all(AppSpacing.page),
              children: [
                Text('عن المطبخ', style: t.titleMedium),
                const SizedBox(height: 8),
                Text(b.description, style: t.bodyLarge),
                const SizedBox(height: 20),
                Text('ساعات العمل', style: t.titleMedium),
                const SizedBox(height: 8),
                SoftCard(
                  child: Column(
                    children: [
                      for (final d in AppDate.weekOrder)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  AppDate.weekdays[d]!,
                                  style: TextStyle(
                                    fontWeight: d == DateTime.now().weekday ? FontWeight.w800 : FontWeight.w500,
                                  ),
                                ),
                              ),
                              Text(() {
                                final h = b.hoursFor(d);
                                if (h == null) return 'غير محدد';
                                if (!h.isOpen) return 'مسكّر';
                                return '${AppDate.minutesOfDay(h.openMinute)} - ${AppDate.minutesOfDay(h.closeMinute)}';
                              }()),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('مناطق التوصيل', style: t.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: b.deliveryAreas.isEmpty
                      ? [const InfoPill(icon: Icons.public_rounded, label: 'بوصّل لكل المناطق')]
                      : [for (final a in b.deliveryAreas) InfoPill(icon: Icons.place_outlined, label: a)],
                ),
                const SizedBox(height: 20),
                Text('التواصل', style: t.titleMedium),
                const SizedBox(height: 8),
                SoftCard(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: ListTile(
                    leading: const Icon(Icons.phone_rounded, color: AppColors.primary),
                    title: Text(Validators.localPhone(b.phone), textDirection: TextDirection.ltr,
                        textAlign: TextAlign.right),
                    subtitle: const Text('اتصل بالمطبخ للاستفسار'),
                    onTap: () => launchUrl(Uri(scheme: 'tel', path: b.phone)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.color, required this.background, required this.text});
  final IconData icon;
  final Color color;
  final Color background;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600, height: 1.4))),
          ],
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(height: 4),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5)),
          ],
        ),
      );
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  _TabsHeader(this.tabBar);
  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      ColoredBox(color: AppColors.background, child: tabBar);

  @override
  bool shouldRebuild(covariant _TabsHeader oldDelegate) => oldDelegate.tabBar != tabBar;
}

/// Small helper used by other screens to open a kitchen.
void openBusiness(BuildContext context, String id) => context.push(Routes.business(id));
