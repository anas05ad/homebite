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
import 'cart_controller.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final summary = ref.watch(cartSummaryProvider);
    final products = ref.watch(productsProvider).value ?? const [];
    final byId = {for (final p in products) p.id: p};
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('سلتي'),
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: () async {
                final ok = await confirmDialog(context,
                    title: 'تفضّي السلة؟', message: 'رح نشيل كل الأصناف من السلة.', destructive: true);
                if (ok) ref.read(cartProvider.notifier).clear();
              },
              child: const Text('فضّي', style: TextStyle(color: AppColors.error)),
            ),
        ],
      ),
      body: cart.isEmpty
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'سلتك فاضية',
              message: 'دوّر على أكلة بيتية طيبة وضيفها هون.',
              actionLabel: 'تصفّح المطابخ',
              onAction: () => context.go(Routes.home),
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.page),
              children: [
                SoftCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => context.push(Routes.business(cart.businessId!)),
                  child: Row(
                    children: [
                      if (summary != null)
                        AppImage(summary.business.logo, width: 44, height: 44, radius: BorderRadius.circular(12)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('طلبك من', style: t.bodySmall),
                            Text(cart.businessName, style: t.titleSmall),
                          ],
                        ),
                      ),
                      const Text('ضيف كمان', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final line in cart.items) ...[
                  _CartLine(line: line, product: byId[line.productId]),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                const _PromoField(),
                const SizedBox(height: 16),
                if (summary != null) _Totals(summary: summary),
                if (summary != null && !summary.meetsMinimum) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      'الحد الأدنى للطلب ${Money.format(summary.business.minOrderFils)}. ضيف كمان ${Money.format(summary.missingForMinimum)} عشان تكمّل.',
                      style: const TextStyle(color: Color(0xFF9A6200), fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                if (summary != null && !summary.business.canReceiveOrders) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(14)),
                    child: Text('${summary.business.name} موقفين الطلبات هلأ.',
                        style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
                  ),
                ],
                const SizedBox(height: 100),
              ],
            ),
      bottomNavigationBar: cart.isEmpty || summary == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  onPressed: summary.meetsMinimum && summary.business.canReceiveOrders
                      ? () => context.push(Routes.checkout)
                      : null,
                  child: Row(
                    children: [
                      const Expanded(child: Text('كمّل للدفع')),
                      Text(Money.format(summary.totalFils)),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _CartLine extends ConsumerWidget {
  const _CartLine({required this.line, required this.product});
  final CartItem line;
  final Product? product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final unavailable = product == null || !product!.canOrder;
    return SoftCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppImage(line.image, width: 70, height: 70, radius: BorderRadius.circular(14)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(line.name, style: t.titleSmall),
                    if (line.optionsSummary.isNotEmpty)
                      Text(line.optionsSummary, style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (line.note.isNotEmpty)
                      Text('ملاحظة: ${line.note}', style: t.bodySmall?.copyWith(color: AppColors.primaryDark)),
                    const SizedBox(height: 6),
                    Text(Money.format(line.lineTotalFils), style: const TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
          if (unavailable)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('هاد الصنف خلص، احذفه عشان تكمّل',
                  style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton.icon(
                onPressed: () async {
                  final note = await askText(context,
                      title: 'تعليمات خاصة لـ «${line.name}»', hint: 'مثلاً: بدون بصل', confirmLabel: 'حفظ');
                  if (note != null) ref.read(cartProvider.notifier).updateNote(line.lineId, note);
                },
                icon: const Icon(Icons.edit_note_rounded, size: 20),
                label: Text(line.note.isEmpty ? 'ضيف ملاحظة' : 'عدّل الملاحظة'),
              ),
              const Spacer(),
              QuantityStepper(
                compact: true,
                min: 0,
                value: line.quantity,
                max: product?.availableQty ?? line.quantity,
                onChanged: (v) {
                  final ok = ref
                      .read(cartProvider.notifier)
                      .setQuantity(line.lineId, v, maxForProduct: product?.availableQty);
                  if (!ok) showAppSnack(context, 'باقي ${product?.availableQty ?? 0} بس من «${line.name}»', error: true);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PromoField extends ConsumerStatefulWidget {
  const _PromoField();

  @override
  ConsumerState<_PromoField> createState() => _PromoFieldState();
}

class _PromoFieldState extends ConsumerState<_PromoField> {
  final _code = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final code = _code.text.trim();
    if (code.isEmpty) return;
    setState(() => _loading = true);
    try {
      final promo = await ref.read(catalogRepositoryProvider).findPromotion(code);
      if (!mounted) return;
      if (promo == null) {
        showAppSnack(context, 'الكود «$code» مش صحيح', error: true);
        return;
      }
      ref.read(cartProvider.notifier).applyPromotion(promo);
      final s = ref.read(cartSummaryProvider);
      if (s?.promoError != null) {
        showAppSnack(context, s!.promoError!, error: true);
      } else {
        showAppSnack(context, 'تم تطبيق ${promo.valueLabel}', success: true);
      }
      _code.clear();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final promo = ref.watch(cartProvider.select((c) => c.promotion));
    final error = ref.watch(cartSummaryProvider.select((s) => s?.promoError));
    if (promo != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: error == null ? AppColors.successSoft : AppColors.warningSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(Icons.local_offer_rounded, color: error == null ? AppColors.success : AppColors.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${promo.code} • ${promo.valueLabel}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  if (error != null) Text(error, style: const TextStyle(fontSize: 12.5)),
                ],
              ),
            ),
            IconButton(
              onPressed: () => ref.read(cartProvider.notifier).removePromotion(),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              hintText: 'عندك كود خصم؟',
              prefixIcon: Icon(Icons.local_offer_outlined),
            ),
            onSubmitted: (_) => _apply(),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: _loading ? null : _apply,
            child: _loading
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('طبّق'),
          ),
        ),
      ],
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.summary});
  final CartSummary summary;

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value, {bool bold = false, Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500, fontSize: bold ? 17 : 15)),
              ),
              Text(value,
                  style: TextStyle(
                      fontWeight: bold ? FontWeight.w800 : FontWeight.w600, fontSize: bold ? 17 : 15, color: color)),
            ],
          ),
        );
    return SoftCard(
      child: Column(
        children: [
          row('المجموع', Money.format(summary.subtotalFils)),
          row('التوصيل', summary.deliveryFeeFils == 0 ? 'مجاني' : Money.format(summary.deliveryFeeFils)),
          if (summary.discountFils > 0)
            row('الخصم', '- ${Money.format(summary.discountFils)}', color: AppColors.success),
          const Divider(height: 20),
          row('المجموع الكلي', Money.format(summary.totalFils), bold: true),
        ],
      ),
    );
  }
}
