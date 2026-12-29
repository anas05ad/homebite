import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../businesses/widgets/business_cards.dart';
import '../businesses/widgets/review_list.dart';
import '../cart/add_to_cart_flow.dart';
import '../cart/cart_controller.dart';
import '../favorites/favorite_button.dart';
import 'recently_viewed_controller.dart';

class ProductScreen extends ConsumerStatefulWidget {
  const ProductScreen({super.key, required this.productId});
  final String productId;

  @override
  ConsumerState<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends ConsumerState<ProductScreen> {
  final _note = TextEditingController();
  final Map<String, OptionChoice> _choices = {};
  final Set<String> _addons = {};
  int _qty = 1;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(recentlyViewedIdsProvider.notifier).add(widget.productId);
    });
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _initDefaults(Product p) {
    if (_initialized) return;
    _initialized = true;
    for (final g in p.optionGroups) {
      if (g.choices.isNotEmpty) _choices[g.title] = g.choices.first;
    }
  }

  int _unitPrice(Product p) =>
      p.priceFils +
      _choices.values.fold<int>(0, (s, c) => s + c.priceDeltaFils) +
      p.addons.where((a) => _addons.contains(a.id)).fold<int>(0, (s, a) => s + a.priceFils);

  Future<void> _add(Product p, Business b) async {
    final ok = await addToCartFlow(
      context,
      ref,
      product: p,
      business: b,
      choices: Map.of(_choices),
      addons: p.addons.where((a) => _addons.contains(a.id)).toList(),
      quantity: _qty,
      note: _note.text,
    );
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productProvider(widget.productId));
    return productAsync.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (e, _) => Scaffold(appBar: AppBar(), body: ErrorView(error: e)),
      data: (p) {
        if (p == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(icon: Icons.no_food_outlined, title: 'هاد الصنف مش موجود'),
          );
        }
        _initDefaults(p);
        final business = ref.watch(businessProvider(p.businessId)).value;
        final reviews = ref.watch(productReviewsProvider(p.id)).value ?? const [];
        final inCart = ref.watch(cartProvider.select((c) => c.quantityOf(p.id)));
        final maxQty = (p.availableQty - inCart).clamp(0, 99);
        final t = Theme.of(context).textTheme;
        final orderable = p.canOrder && (business?.canReceiveOrders ?? false) && maxQty > 0;

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 300,
                backgroundColor: Colors.white,
                leading: Padding(
                  padding: const EdgeInsets.all(6),
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: BackButton(color: AppColors.text, onPressed: () => context.pop()),
                  ),
                ),
                actions: [
                  Padding(padding: const EdgeInsets.all(6), child: FavoriteButton.product(p.id, onImage: true)),
                ],
                flexibleSpace: FlexibleSpaceBar(background: AppImage(p.image)),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.page, 18, AppSpacing.page, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: t.headlineSmall?.copyWith(fontSize: 23)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(Money.format(p.priceFils),
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
                          if (p.unitLabel.isNotEmpty) Text('  / ${p.unitLabel}', style: t.bodyMedium),
                          const Spacer(),
                          RatingBadge(p.rating, count: p.reviewCount),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(p.description, style: t.bodyLarge?.copyWith(color: AppColors.textMuted)),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          InfoPill(icon: Icons.timer_outlined, label: 'التحضير ${prepRange(p.prepMinutes)}'),
                          if (!p.canOrder)
                            const InfoPill(
                              icon: Icons.block_rounded,
                              label: 'خلصت الكمية',
                              color: AppColors.error,
                              background: AppColors.errorSoft,
                            )
                          else
                            InfoPill(
                              icon: Icons.inventory_2_outlined,
                              label: p.isLowStock ? 'باقي ${p.availableQty} بس' : 'متوفر ${p.availableQty}',
                              color: p.isLowStock ? AppColors.error : AppColors.success,
                              background: p.isLowStock ? AppColors.errorSoft : AppColors.successSoft,
                            ),
                        ],
                      ),
                      if (business != null) ...[
                        const SizedBox(height: 16),
                        SoftCard(
                          padding: const EdgeInsets.all(10),
                          onTap: () => context.push(Routes.business(business.id)),
                          child: Row(
                            children: [
                              AppImage(business.logo, width: 44, height: 44, radius: BorderRadius.circular(12)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(business.name, style: t.titleSmall),
                                    Text(business.area, style: t.bodySmall),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_left_rounded),
                            ],
                          ),
                        ),
                      ],
                      for (final g in p.optionGroups) ...[
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Text(g.title, style: t.titleMedium),
                            const SizedBox(width: 8),
                            if (g.required)
                              const InfoPill(icon: Icons.check_rounded, label: 'مطلوب'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        RadioGroup<String>(
                          groupValue: _choices[g.title]?.id,
                          onChanged: (id) => setState(
                            () => _choices[g.title] = g.choices.firstWhere((c) => c.id == id),
                          ),
                          child: Column(
                            children: [
                              for (final c in g.choices)
                                RadioListTile<String>(
                                  value: c.id,
                                  contentPadding: EdgeInsets.zero,
                                  activeColor: AppColors.primary,
                                  title: Text(c.name),
                                  secondary: Text(
                                    c.priceDeltaFils == 0
                                        ? ''
                                        : '${c.priceDeltaFils > 0 ? '+' : ''}${Money.format(c.priceDeltaFils)}',
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      if (p.addons.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Text('إضافات', style: t.titleMedium),
                        Text('اختياري', style: t.bodySmall),
                        for (final a in p.addons)
                          CheckboxListTile(
                            value: _addons.contains(a.id),
                            contentPadding: EdgeInsets.zero,
                            activeColor: AppColors.primary,
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (v) => setState(() => v == true ? _addons.add(a.id) : _addons.remove(a.id)),
                            title: Text(a.name),
                            secondary: Text('+${Money.format(a.priceFils)}',
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                      ],
                      const SizedBox(height: 22),
                      Text('تعليمات خاصة', style: t.titleMedium),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _note,
                        maxLines: 2,
                        maxLength: 200,
                        decoration: const InputDecoration(hintText: 'مثلاً: بدون بصل، أو الحار عالجنب'),
                      ),
                      if (reviews.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text('شو قالوا الناس', style: t.titleMedium),
                        const SizedBox(height: 10),
                        for (final r in reviews.take(5)) ...[ReviewCard(r), const SizedBox(height: 10)],
                      ],
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 16)],
              ),
              child: Row(
                children: [
                  QuantityStepper(
                    value: _qty,
                    min: 1,
                    max: maxQty < 1 ? 1 : maxQty,
                    onChanged: (v) => setState(() => _qty = v),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FilledButton(
                      onPressed: orderable && business != null ? () => _add(p, business) : null,
                      child: Text(
                        !p.canOrder
                            ? 'خلصت الكمية'
                            : !(business?.canReceiveOrders ?? false)
                                ? 'المطبخ موقف الطلبات'
                                : maxQty == 0
                                    ? 'كل الكمية بسلتك'
                                    : 'ضيف للسلة • ${Money.format(_unitPrice(p) * _qty)}',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
