import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/order_status_ui.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../orders/order_providers.dart';
import 'seller_order_actions.dart';

class SellerOrderDetailsScreen extends ConsumerWidget {
  const SellerOrderDetailsScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderProvider(orderId));
    final user = ref.watch(currentUserProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(order.value?.code ?? 'الطلب')),
      body: order.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (o) {
          // Business rule 2 + privacy: customer details only for the owning kitchen.
          if (o == null || (o.businessOwnerId != user?.id && !(user?.isAdmin ?? false))) {
            return const EmptyState(icon: Icons.lock_outline_rounded, title: 'ما عندك صلاحية على هاد الطلب');
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              Row(
                children: [
                  StatusChip(o.status),
                  const Spacer(),
                  Text(AppDate.dateTime(o.createdAt), style: t.bodySmall),
                ],
              ),
              if (o.cancelReason != null) ...[
                const SizedBox(height: 8),
                Text('سبب الإلغاء: ${o.cancelReason}', style: const TextStyle(color: AppColors.error)),
              ],
              const SizedBox(height: 14),
              Text('الزبون', style: t.titleMedium),
              const SizedBox(height: 8),
              SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_outline_rounded, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(child: Text(o.customerName, style: const TextStyle(fontWeight: FontWeight.w800))),
                        if (o.status.isActive)
                          FilledButton.tonalIcon(
                            onPressed: () => launchUrl(Uri(scheme: 'tel', path: o.customerPhone)),
                            icon: const Icon(Icons.phone_rounded, size: 18),
                            label: Text(Validators.localPhone(o.customerPhone), textDirection: TextDirection.ltr),
                          ),
                      ],
                    ),
                    const Divider(height: 22),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on_outlined, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(o.address.summary, style: const TextStyle(fontWeight: FontWeight.w600)),
                              if (o.address.details.isNotEmpty) Text(o.address.details, style: t.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (o.deliveryNotes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('تعليمات التوصيل: ${o.deliveryNotes}',
                          style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('الأصناف', style: t.titleMedium),
              const SizedBox(height: 8),
              SoftCard(
                child: Column(
                  children: [
                    for (final i in o.items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                              child: Text('${i.quantity}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(i.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                                  if (i.optionsSummary.isNotEmpty) Text(i.optionsSummary, style: t.bodySmall),
                                  if (i.note.isNotEmpty)
                                    Text('📝 ${i.note}',
                                        style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                            Text(Money.format(i.lineTotalFils)),
                          ],
                        ),
                      ),
                    const Divider(height: 22),
                    Row(
                      children: [
                        const Expanded(child: Text('قيمة الأكل', style: TextStyle(fontWeight: FontWeight.w800))),
                        Text(Money.format(o.subtotalFils), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(child: Text('بيدفع الزبون (${o.paymentMethod.label})', style: t.bodySmall)),
                        Text(Money.format(o.totalFils), style: t.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('سجل الطلب', style: t.titleMedium),
              const SizedBox(height: 8),
              SoftCard(
                child: Column(
                  children: [
                    for (final e in o.statusHistory)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Icon(e.status.icon, size: 18, color: e.status.color),
                            const SizedBox(width: 8),
                            Expanded(child: Text(e.status.label)),
                            Text(AppDate.time(e.at), style: t.bodySmall),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 100),
            ],
          );
        },
      ),
      bottomNavigationBar: order.value != null && order.value!.status.isActive && order.value!.businessOwnerId == user?.id
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SellerOrderActions(order: order.value!),
              ),
            )
          : null,
    );
  }
}
