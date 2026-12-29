import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/order_status_ui.dart';
import '../../data/models/models.dart';
import 'seller_order_actions.dart';
import 'seller_providers.dart';

class SellerOrdersTab extends ConsumerStatefulWidget {
  const SellerOrdersTab({super.key});

  @override
  ConsumerState<SellerOrdersTab> createState() => _SellerOrdersTabState();
}

class _SellerOrdersTabState extends ConsumerState<SellerOrdersTab> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(sellerOrdersProvider);
    return orders.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(sellerOrdersProvider)),
      data: (all) {
        final pending = all.where((o) => o.status == OrderStatus.pending).toList();
        final inProgress = all.where((o) => o.status.isActive && o.status != OrderStatus.pending).toList();
        final done = all.where((o) => !o.status.isActive).toList();
        final lists = [pending, inProgress, done];
        final list = lists[_filter];
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 4),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: [
                    ButtonSegment(value: 0, label: Text('جديدة (${pending.length})')),
                    ButtonSegment(value: 1, label: Text('قيد التنفيذ (${inProgress.length})')),
                    ButtonSegment(value: 2, label: Text('السابقة (${done.length})')),
                  ],
                  selected: {_filter},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _filter = s.first),
                ),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? EmptyState(
                      icon: _filter == 0 ? Icons.notifications_none_rounded : Icons.inbox_outlined,
                      title: _filter == 0 ? 'ما في طلبات جديدة هلأ' : 'ما في طلبات هون',
                      message: _filter == 0 ? 'أول ما يوصلك طلب جديد رح يظهر هون.' : null,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.page),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _OrderCard(order: list[i]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final o = order;
    return SoftCard(
      padding: const EdgeInsets.all(14),
      color: o.status == OrderStatus.pending ? AppColors.cream : null,
      onTap: () => context.push(Routes.sellerOrder(o.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(o.code, style: t.titleMedium),
              const SizedBox(width: 8),
              Text(AppDate.relative(o.createdAt), style: t.bodySmall),
              const Spacer(),
              StatusChip(o.status),
            ],
          ),
          const SizedBox(height: 6),
          Text('${o.customerName} • ${o.address.area}', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final i in o.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '${i.quantity}× ${i.name}${i.optionsSummary.isEmpty ? '' : ' (${i.optionsSummary})'}',
                style: t.bodyMedium,
              ),
            ),
          if (o.items.any((i) => i.note.isNotEmpty) || o.deliveryNotes.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('📝 في ملاحظات من الزبون', style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('المجموع: ${Money.format(o.subtotalFils)}', style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(o.paymentMethod.label, style: t.bodySmall),
            ],
          ),
          if (o.status.isActive) ...[
            const SizedBox(height: 12),
            SellerOrderActions(order: o),
          ],
        ],
      ),
    );
  }
}
