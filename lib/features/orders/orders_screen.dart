import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/order_status_ui.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../cart/cart_controller.dart';
import 'order_providers.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('طلباتي')),
        body: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'سجّل دخولك لتشوف طلباتك',
          message: 'بتقدر تتصفح المطابخ بدون تسجيل، بس لازم تسجّل عشان تطلب وتتابع.',
          actionLabel: 'تسجيل الدخول',
          onAction: () => context.push(Routes.loginFrom(Routes.orders)),
        ),
      );
    }
    final orders = ref.watch(myOrdersProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('طلباتي'),
          bottom: const TabBar(tabs: [Tab(text: 'الحالية'), Tab(text: 'السابقة')]),
        ),
        body: orders.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(myOrdersProvider)),
          data: (list) {
            final active = list.where((o) => o.status.isActive).toList();
            final past = list.where((o) => !o.status.isActive).toList();
            Widget build(List<Order> l, String emptyTitle) => l.isEmpty
                ? EmptyState(
                    icon: Icons.ramen_dining_outlined,
                    title: emptyTitle,
                    actionLabel: 'اطلب هلأ',
                    onAction: () => context.go(Routes.home),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    itemCount: l.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => OrderCard(order: l[i]),
                  );
            return TabBarView(
              children: [
                build(active, 'ما عندك طلبات حالية'),
                build(past, 'لسا ما طلبت إشي'),
              ],
            );
          },
        ),
      ),
    );
  }
}

class OrderCard extends ConsumerWidget {
  const OrderCard({super.key, required this.order});
  final Order order;

  Future<void> _reorder(BuildContext context, WidgetRef ref) async {
    final products = ref.read(productsProvider).value ?? const [];
    final business = ref.read(businessesProvider).value?.where((b) => b.id == order.businessId).firstOrNull;
    if (business == null || !business.canReceiveOrders) {
      showAppSnack(context, '${order.businessName} مش متاح هلأ', error: true);
      return;
    }
    final cart = ref.read(cartProvider.notifier);
    if (!ref.read(cartProvider).isEmpty && ref.read(cartProvider).businessId != business.id) {
      final ok = await confirmDialog(context,
          title: 'نفضّي السلة؟', message: 'سلتك فيها أكل من مطبخ ثاني. بدك نبدّلها بهاد الطلب؟');
      if (!ok) return;
    }
    cart.clear();
    var added = 0;
    for (final item in order.items) {
      final p = products.where((x) => x.id == item.productId).firstOrNull;
      if (p == null || !p.canOrder) continue;
      final r = cart.add(product: p, business: business, quantity: item.quantity.clamp(1, p.availableQty), note: item.note,
          choices: {for (final g in p.optionGroups) if (g.choices.isNotEmpty) g.title: g.choices.first});
      if (r == AddToCartResult.added) added++;
    }
    if (!context.mounted) return;
    if (added == 0) {
      showAppSnack(context, 'الأصناف خلصت هلأ للأسف', error: true);
    } else {
      showAppSnack(context, 'رجّعنا طلبك للسلة. تأكد من الخيارات قبل ما تكمّل.', success: true);
      context.push(Routes.cart);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return SoftCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push(Routes.order(order.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppImage(order.businessLogo, width: 48, height: 48, radius: BorderRadius.circular(12)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.businessName, style: t.titleSmall),
                    Text('${order.code} • ${AppDate.dateTime(order.createdAt)}', style: t.bodySmall),
                  ],
                ),
              ),
              StatusChip(order.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            order.items.map((i) => '${i.quantity}× ${i.name}').join('، '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(Money.format(order.totalFils), style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              if (order.status.isActive)
                const Text('تابع الطلب', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800))
              else
                TextButton.icon(
                  onPressed: () => _reorder(context, ref),
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('اطلب مرة ثانية'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
