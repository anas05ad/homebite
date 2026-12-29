import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/order_status_ui.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';

/// Big, clear buttons for moving an order forward. Used in the list and
/// the details screen.
class SellerOrderActions extends ConsumerStatefulWidget {
  const SellerOrderActions({super.key, required this.order});
  final Order order;

  @override
  ConsumerState<SellerOrderActions> createState() => _SellerOrderActionsState();
}

class _SellerOrderActionsState extends ConsumerState<SellerOrderActions> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showAppSnack(context, done, success: true);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject() async {
    final reason = await askText(
      context,
      title: 'ليش رافض الطلب؟',
      suggestions: const ['خلصت الكمية', 'المطبخ مسكّر هلأ', 'المنطقة بعيدة', 'ضغط طلبات'],
      confirmLabel: 'ارفض الطلب',
    );
    if (reason == null) return;
    await _run(
      () => ref.read(orderRepositoryProvider).cancelOrder(widget.order.id, reason: reason, bySeller: true),
      'رفضنا الطلب وخبّرنا الزبون',
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final next = o.status.next;
    if (next == null) return const SizedBox.shrink();
    final repo = ref.read(orderRepositoryProvider);

    return Row(
      children: [
        if (o.status == OrderStatus.pending || o.status == OrderStatus.accepted) ...[
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.errorSoft, width: 1.5),
              minimumSize: const Size(90, 48),
            ),
            onPressed: _busy ? null : _reject,
            child: Text(o.status == OrderStatus.pending ? 'ارفض' : 'الغي'),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: next.color,
              minimumSize: const Size(64, 48),
            ),
            onPressed: _busy ? null : () => _run(() => repo.updateStatus(o.id, next), next.label),
            icon: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Icon(next.icon),
            label: Text(next.sellerAction),
          ),
        ),
      ],
    );
  }
}
