import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/geo.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/models.dart';
import '../../../data/providers.dart';
import '../../../data/services/order_pricing.dart';
import '../../favorites/favorite_button.dart';
import '../../home/delivery_location_controller.dart';

String prepRange(int minutes) {
  if (minutes >= 24 * 60) return 'بالطلب المسبق';
  if (minutes >= 120) return '${(minutes / 60).round()} ساعات';
  return '$minutes-${minutes + 15} د';
}

class _ClosedRibbon extends StatelessWidget {
  const _ClosedRibbon(this.business);
  final Business business;

  @override
  Widget build(BuildContext context) {
    if (business.canReceiveOrders && business.isOpenNow) return const SizedBox.shrink();
    final paused = !business.canReceiveOrders;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: paused ? AppColors.text.withValues(alpha: 0.82) : AppColors.warning,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        paused ? 'موقف الطلبات مؤقتاً' : 'مسكّر هلأ - اطلب مسبقاً',
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Large card used in horizontal "featured" lists.
class BusinessCard extends ConsumerWidget {
  const BusinessCard(this.business, {super.key, this.width = 290});

  final Business business;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = ref.watch(deliveryLocationProvider);
    final settings = ref.watch(settingsProvider).value ?? const PlatformSettings();
    final km = loc.distanceTo(business);
    final fee = OrderPricing.deliveryFee(business, settings, 0);
    final t = Theme.of(context).textTheme;

    return SizedBox(
      width: width,
      child: SoftCard(
        padding: EdgeInsets.zero,
        onTap: () => context.push(Routes.business(business.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AppImage(
                  business.cover,
                  height: 138,
                  width: width,
                  radius: const BorderRadius.vertical(top: Radius.circular(AppSpacing.radius)),
                ),
                PositionedDirectional(top: 10, end: 10, child: FavoriteButton.business(business.id, onImage: true)),
                PositionedDirectional(top: 12, start: 12, child: _ClosedRibbon(business)),
                PositionedDirectional(
                  bottom: -24,
                  start: 14,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: AppColors.softShadow,
                    ),
                    child: ClipOval(child: AppImage(business.logo, width: 54, height: 54)),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 30, 14, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(business.name, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      RatingBadge(business.rating, count: business.reviewCount),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(business.tagline, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    child: Row(
                      children: [
                        InfoPill(icon: Icons.schedule_rounded, label: prepRange(business.prepMinutes)),
                        const SizedBox(width: 6),
                        InfoPill(
                          icon: Icons.delivery_dining_rounded,
                          label: fee == 0 ? 'توصيل مجاني' : Money.format(fee),
                        ),
                        const SizedBox(width: 6),
                        InfoPill(icon: Icons.place_outlined, label: Geo.formatKm(km)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact full-width row used in lists and search results.
class BusinessTile extends ConsumerWidget {
  const BusinessTile(this.business, {super.key});
  final Business business;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = ref.watch(deliveryLocationProvider);
    final km = loc.distanceTo(business);
    final t = Theme.of(context).textTheme;
    final paused = !business.canReceiveOrders;

    return SoftCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(Routes.business(business.id)),
      child: Row(
        children: [
          Opacity(
            opacity: paused ? 0.55 : 1,
            child: AppImage(business.logo, width: 78, height: 78, radius: BorderRadius.circular(16)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(business.name, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(
                  '${business.tagline} • ${business.area}',
                  style: t.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    RatingBadge(business.rating, count: business.reviewCount),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.schedule_rounded, size: 15, color: AppColors.textMuted),
                        const SizedBox(width: 3),
                        Text(prepRange(business.prepMinutes), style: t.bodySmall),
                      ],
                    ),
                    Text(Geo.formatKm(km), style: t.bodySmall),
                  ],
                ),
                if (paused) ...[
                  const SizedBox(height: 6),
                  const Text('موقف الطلبات مؤقتاً',
                      style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700, fontSize: 12.5)),
                ],
              ],
            ),
          ),
          FavoriteButton.business(business.id),
        ],
      ),
    );
  }
}
