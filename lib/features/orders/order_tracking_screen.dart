import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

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
import 'order_providers.dart';
import 'review_sheet.dart';

class OrderTrackingScreen extends ConsumerWidget {
  const OrderTrackingScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderProvider(orderId));
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: Text(order.value == null ? 'تتبع الطلب' : 'طلب ${order.value!.code}')),
      body: order.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (o) {
          // Customers only see their own orders.
          if (o == null || (o.customerId != user?.id && !(user?.isAdmin ?? false))) {
            return const EmptyState(icon: Icons.receipt_long_outlined, title: 'الطلب مش موجود');
          }
          return _Body(order: o);
        },
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.order});
  final Order order;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final reason = await askText(
      context,
      title: 'ليش بدك تلغي الطلب؟',
      suggestions: const ['غيّرت رأيي', 'طلبت بالغلط', 'بدي أعدّل الطلب', 'الوقت طويل'],
      confirmLabel: 'الغي الطلب',
    );
    if (reason == null) return;
    try {
      await ref.read(orderRepositoryProvider).cancelOrder(order.id, reason: reason, bySeller: false);
      if (context.mounted) showAppSnack(context, 'انلغى الطلب', success: true);
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final o = order;
    final cancelled = o.status == OrderStatus.cancelled;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        _StatusHero(order: o),
        const SizedBox(height: 16),
        if (!cancelled) ...[
          SoftCard(child: _Timeline(order: o)),
          const SizedBox(height: 16),
        ],
        if (o.status == OrderStatus.delivered && !o.reviewed)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SoftCard(
              color: AppColors.cream,
              onTap: () => showReviewSheet(context, o),
              child: const Row(
                children: [
                  Icon(Icons.star_rounded, color: AppColors.star, size: 32),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('كيف كان الأكل؟', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text('تقييمك بيساعد المطبخ وبيساعد غيرك يختار'),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_left_rounded),
                ],
              ),
            ),
          ),
        SoftCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              AppImage(o.businessLogo, width: 50, height: 50, radius: BorderRadius.circular(14)),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () => context.push(Routes.business(o.businessId)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.businessName, style: t.titleSmall),
                      Text('مطبخ بيتي', style: t.bodySmall),
                    ],
                  ),
                ),
              ),
              if (o.businessPhone.isNotEmpty)
                IconButton.filledTonal(
                  onPressed: () => launchUrl(Uri(scheme: 'tel', path: o.businessPhone)),
                  icon: const Icon(Icons.phone_rounded),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('تفاصيل الطلب', style: t.titleMedium),
        const SizedBox(height: 8),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final i in o.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i.quantity}×  ', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(i.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            if (i.optionsSummary.isNotEmpty) Text(i.optionsSummary, style: t.bodySmall),
                            if (i.note.isNotEmpty) Text('ملاحظة: ${i.note}', style: t.bodySmall),
                          ],
                        ),
                      ),
                      Text(Money.format(i.lineTotalFils)),
                    ],
                  ),
                ),
              const Divider(height: 20),
              _Row('المجموع', Money.format(o.subtotalFils)),
              _Row('التوصيل', o.deliveryFeeFils == 0 ? 'مجاني' : Money.format(o.deliveryFeeFils)),
              if (o.discountFils > 0) _Row('الخصم (${o.promoCode})', '- ${Money.format(o.discountFils)}'),
              _Row('المجموع الكلي', Money.format(o.totalFils), bold: true),
              _Row('طريقة الدفع', o.paymentMethod.label),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('التوصيل', style: t.titleMedium),
        const SizedBox(height: 8),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${o.address.label}: ${o.address.summary}')),
                ],
              ),
              if (o.address.details.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(o.address.details, style: t.bodySmall),
              ],
              if (o.deliveryNotes.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('تعليمات: ${o.deliveryNotes}', style: t.bodySmall),
              ],
            ],
          ),
        ),
        if (o.status == OrderStatus.pending) ...[
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => _cancel(context, ref),
            icon: const Icon(Icons.close_rounded),
            label: const Text('الغي الطلب'),
          ),
          const SizedBox(height: 6),
          Text('بتقدر تلغي الطلب قبل ما يوافق عليه المطبخ.', style: t.bodySmall, textAlign: TextAlign.center),
        ],
        const SizedBox(height: 30),
      ],
    );
  }
}

class _StatusHero extends StatefulWidget {
  const _StatusHero({required this.order});
  final Order order;

  @override
  State<_StatusHero> createState() => _StatusHeroState();
}

class _StatusHeroState extends State<_StatusHero> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final s = o.status;
    final steps = OrderStatusX.progressSteps;
    final progress = s == OrderStatus.cancelled ? 1.0 : (steps.indexOf(s) + 1) / steps.length;
    final eta = o.estimatedArrival;
    final minutesLeft = eta.difference(DateTime.now()).inMinutes;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [s.color, Color.lerp(s.color, Colors.black, 0.18)!]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: s.color.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ScaleTransition(
                scale: s.isActive ? Tween(begin: 0.9, end: 1.08).animate(_pulse) : const AlwaysStoppedAnimation(1),
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), shape: BoxShape.circle),
                  child: Icon(s.icon, color: Colors.white, size: 32),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.label,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                    if (s.isActive)
                      Text(
                        minutesLeft > 0 ? 'بيوصلك تقريباً الساعة ${AppDate.time(eta)}' : 'صار قريب كتير!',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            s == OrderStatus.cancelled && o.cancelReason != null
                ? '${s.customerMessage}\nالسبب: ${o.cancelReason}'
                : s.customerMessage,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.95), height: 1.5),
          ),
          if (s != OrderStatus.cancelled) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 8,
                  color: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final steps = OrderStatusX.progressSteps;
    final current = steps.indexOf(order.status);
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i <= current ? steps[i].color : AppColors.border,
                    ),
                    child: Icon(i < current ? Icons.check_rounded : steps[i].icon, size: 17, color: Colors.white),
                  ),
                  if (i < steps.length - 1)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      width: 3,
                      height: 26,
                      color: i < current ? steps[i].color : AppColors.border,
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    steps[i].label,
                    style: TextStyle(
                      fontWeight: i == current ? FontWeight.w800 : FontWeight.w600,
                      color: i <= current ? AppColors.text : AppColors.textHint,
                    ),
                  ),
                ),
              ),
              if (order.timeOf(steps[i]) != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(AppDate.time(order.timeOf(steps[i])!),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                ),
            ],
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
            Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
          ],
        ),
      );
}
