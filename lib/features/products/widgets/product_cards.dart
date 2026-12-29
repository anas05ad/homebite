import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/models.dart';
import '../../../data/providers.dart';
import '../../cart/add_to_cart_flow.dart';
import '../../cart/cart_controller.dart';

/// Quick add when the product has no required choices; otherwise opens it.
Future<void> quickAdd(BuildContext context, WidgetRef ref, Product product) async {
  final needsChoice = product.optionGroups.any((g) => g.required && g.choices.length > 1);
  final business = ref.read(businessProvider(product.businessId)).value ??
      (ref.read(businessesProvider).value ?? const []).where((b) => b.id == product.businessId).firstOrNull;
  if (needsChoice || business == null) {
    context.push(Routes.product(product.id));
    return;
  }
  final choices = {
    for (final g in product.optionGroups)
      if (g.choices.isNotEmpty) g.title: g.choices.first,
  };
  await addToCartFlow(context, ref, product: product, business: business, choices: choices);
}

class _SoldOutOverlay extends StatelessWidget {
  const _SoldOutOverlay();

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: AppColors.text, borderRadius: BorderRadius.circular(20)),
            child: const Text('خلصت الكمية', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ),
      );
}

/// Vertical card for horizontal carousels.
class ProductCard extends ConsumerWidget {
  const ProductCard(this.product, {super.key, this.width = 172});

  final Product product;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return SizedBox(
      width: width,
      child: SoftCard(
        padding: const EdgeInsets.all(8),
        onTap: () => context.push(Routes.product(product.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AppImage(product.image, height: 118, width: width, radius: BorderRadius.circular(16)),
                if (!product.canOrder) const _SoldOutOverlay(),
                if (product.isLowStock)
                  PositionedDirectional(
                    top: 8,
                    start: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(20)),
                      child: Text('باقي ${product.availableQty}',
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 40,
                    child: Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall?.copyWith(height: 1.3),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(product.businessName, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          Money.format(product.priceFils),
                          style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primaryDark, fontSize: 15),
                        ),
                      ),
                      _AddButton(product: product),
                    ],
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

class _AddButton extends ConsumerWidget {
  const _AddButton({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inCart = ref.watch(cartProvider.select((c) => c.quantityOf(product.id)));
    final enabled = product.canOrder;
    return Material(
      color: enabled ? AppColors.primary : AppColors.border,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? () => quickAdd(context, ref, product) : null,
        child: SizedBox(
          width: 34,
          height: 34,
          child: inCart > 0
              ? Center(
                  child: Text('$inCart', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                )
              : const Icon(Icons.add_rounded, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

/// Row used in a kitchen's menu and in search results.
class ProductTile extends ConsumerWidget {
  const ProductTile(this.product, {super.key, this.showBusiness = false});

  final Product product;
  final bool showBusiness;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final inCart = ref.watch(cartProvider.select((c) => c.quantityOf(product.id)));
    return InkWell(
      onTap: () => context.push(Routes.product(product.id)),
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (inCart > 0) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                          decoration:
                              BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                          child: Text('$inCart×',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Expanded(child: Text(product.name, style: t.titleSmall?.copyWith(fontSize: 15.5))),
                    ],
                  ),
                  if (showBusiness) ...[
                    const SizedBox(height: 2),
                    Text(product.businessName, style: t.bodySmall?.copyWith(color: AppColors.primaryDark)),
                  ],
                  const SizedBox(height: 4),
                  Text(product.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.bodySmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(Money.format(product.priceFils),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      if (product.unitLabel.isNotEmpty)
                        Text(' / ${product.unitLabel}', style: t.bodySmall),
                      const SizedBox(width: 10),
                      if (product.reviewCount > 0) RatingBadge(product.rating),
                    ],
                  ),
                  if (product.isLowStock) ...[
                    const SizedBox(height: 6),
                    Text('باقي ${product.availableQty} بس!',
                        style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Stack(
              clipBehavior: Clip.none,
              children: [
                AppImage(product.image, width: 104, height: 104, radius: BorderRadius.circular(16)),
                if (!product.canOrder) const _SoldOutOverlay(),
                if (product.canOrder)
                  PositionedDirectional(bottom: -6, end: -6, child: _AddButton(product: product)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
