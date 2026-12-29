import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import 'seller_providers.dart';

class SellerProductsTab extends ConsumerWidget {
  const SellerProductsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(sellerProductsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-product',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push(Routes.sellerProduct()),
        icon: const Icon(Icons.add_rounded),
        label: const Text('ضيف صنف', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: products.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.restaurant_menu_rounded,
                title: 'المنيو فاضي',
                message: 'ضيف أول صنف عشان يقدروا الزبائن يطلبوا منك.',
                actionLabel: 'ضيف صنف',
                onAction: () => context.push(Routes.sellerProduct()),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.page, AppSpacing.page, 100),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _ProductRow(product: list[i]),
              ),
      ),
    );
  }
}

class _ProductRow extends ConsumerWidget {
  const _ProductRow({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = product;
    final t = Theme.of(context).textTheme;
    final repo = ref.read(sellerRepositoryProvider);
    return SoftCard(
      padding: const EdgeInsets.all(10),
      onTap: () => context.push(Routes.sellerProduct(p.id)),
      child: Row(
        children: [
          Opacity(
            opacity: p.canOrder ? 1 : 0.5,
            child: AppImage(p.image, width: 64, height: 64, radius: BorderRadius.circular(14)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(Money.format(p.priceFils), style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(
                  !p.isAvailable
                      ? 'مخفي عن الزبائن'
                      : p.availableQty == 0
                          ? 'خلصت الكمية'
                          : 'الكمية: ${p.availableQty}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.canOrder ? AppColors.success : AppColors.error,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Switch(
                value: p.isAvailable,
                onChanged: (v) => repo.saveProduct(p.copyWith(isAvailable: v)).catchError((Object e) {
                  if (context.mounted) showErrorSnack(context, e);
                }),
              ),
              Text(p.isAvailable ? 'متوفر' : 'مخفي', style: t.bodySmall),
            ],
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'edit') {
                context.push(Routes.sellerProduct(p.id));
              } else if (v == 'restock') {
                await repo.saveProduct(p.copyWith(availableQty: p.availableQty + 10, isAvailable: true));
                if (context.mounted) showAppSnack(context, 'زدنا 10 على الكمية', success: true);
              } else if (v == 'delete') {
                final ok = await confirmDialog(context,
                    title: 'تحذف «${p.name}»؟',
                    message: 'رح ينشال من المنيو نهائياً. الطلبات القديمة ما بتتأثر.',
                    destructive: true,
                    confirmLabel: 'احذف');
                if (ok) {
                  try {
                    await repo.deleteProduct(p.id);
                  } catch (e) {
                    if (context.mounted) showErrorSnack(context, e);
                  }
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('تعديل')),
              PopupMenuItem(value: 'restock', child: Text('زيد الكمية 10')),
              PopupMenuItem(value: 'delete', child: Text('حذف', style: TextStyle(color: AppColors.error))),
            ],
          ),
        ],
      ),
    );
  }
}
