import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/common.dart';
import 'seller_providers.dart';

class SellerAnalyticsTab extends ConsumerWidget {
  const SellerAnalyticsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(sellerAnalyticsProvider);
    final business = ref.watch(myBusinessProvider).value;
    final t = Theme.of(context).textTheme;
    final monthChange = a.lastMonthFils == 0 ? null : ((a.thisMonthFils - a.lastMonthFils) * 100 / a.lastMonthFils).round();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            _Kpi(icon: Icons.today_rounded, label: 'مبيعات اليوم', value: Money.format(a.todayFils), note: '${a.todayOrders} طلبات اليوم'),
            _Kpi(
              icon: Icons.calendar_month_rounded,
              label: 'مبيعات هالشهر',
              value: Money.format(a.thisMonthFils),
              note: monthChange == null ? 'أول شهر إلك' : '${monthChange >= 0 ? '+' : ''}$monthChange٪ عن الشهر الماضي',
              noteColor: monthChange == null ? null : (monthChange >= 0 ? AppColors.success : AppColors.error),
            ),
            _Kpi(icon: Icons.payments_rounded, label: 'إجمالي المبيعات', value: Money.format(a.totalSalesFils), note: 'متوسط الطلب ${Money.format(a.averageOrderFils)}'),
            _Kpi(
              icon: Icons.receipt_long_rounded,
              label: 'عدد الطلبات',
              value: '${a.ordersCount}',
              note: '${a.deliveredCount} توصّل • ${a.cancelledCount} ملغي',
            ),
          ],
        ),
        const SizedBox(height: 16),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المبيعات آخر 7 أيام', style: t.titleMedium),
              const SizedBox(height: 16),
              _BarChart(days: a.last7Days),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SoftCard(
          child: Row(
            children: [
              const Icon(Icons.star_rounded, color: AppColors.star, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('تقييم الزبائن', style: t.titleSmall),
                    Text('${business?.reviewCount ?? 0} تقييم', style: t.bodySmall),
                  ],
                ),
              ),
              Text((business?.rating ?? 0).toStringAsFixed(1),
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الأكثر مبيعاً', style: t.titleMedium),
              const SizedBox(height: 8),
              if (a.bestSellers.isEmpty)
                Text('لسا ما في مبيعات مكتملة.', style: t.bodySmall)
              else
                for (var i = 0; i < a.bestSellers.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: i == 0 ? AppColors.primary : AppColors.cream,
                          child: Text('${i + 1}',
                              style: TextStyle(
                                  color: i == 0 ? Colors.white : AppColors.primaryDark, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(a.bestSellers[i].name, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Text('${a.bestSellers[i].quantity} مرة', style: t.bodySmall),
                        const SizedBox(width: 10),
                        Text(Money.format(a.bestSellers[i].revenueFils), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.icon, required this.label, required this.value, required this.note, this.noteColor});
  final IconData icon;
  final String label;
  final String value;
  final String note;
  final Color? noteColor;

  @override
  Widget build(BuildContext context) => SoftCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(child: Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5))),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            Text(note,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: noteColor ?? AppColors.textMuted, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.days});
  final List<({DateTime day, int fils})> days;

  @override
  Widget build(BuildContext context) {
    final max = days.fold<int>(0, (m, d) => d.fils > m ? d.fils : m);
    const height = 140.0;
    return SizedBox(
      height: height + 44,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final d in days)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(d.fils == 0 ? '' : Money.amount(d.fils),
                      style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: max == 0 ? 0 : d.fils / max),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => Container(
                      height: 4 + v * height,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: d.day.day == DateTime.now().day ? AppColors.primary : AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(AppDate.shortWeekdays[d.day.weekday]!,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
