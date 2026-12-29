import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';

Future<void> showReviewSheet(BuildContext context, Order order) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReviewSheet(order: order),
    );

class _ReviewSheet extends ConsumerStatefulWidget {
  const _ReviewSheet({required this.order});
  final Order order;

  @override
  ConsumerState<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<_ReviewSheet> {
  int _rating = 5;
  final _comment = TextEditingController();
  bool _sending = false;

  static const _labels = {1: 'مش منيح', 2: 'مقبول', 3: 'منيح', 4: 'طيب كتير', 5: 'بيجنن! 😍'};

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _sending = true);
    try {
      await ref.read(reviewRepositoryProvider).submitReview(Review(
            id: 'r-${const Uuid().v4()}',
            orderId: widget.order.id,
            businessId: widget.order.businessId,
            productIds: widget.order.items.map((i) => i.productId).toList(),
            customerId: user.id,
            customerName: user.name,
            rating: _rating,
            comment: _comment.text.trim(),
            createdAt: DateTime.now(),
          ));
      if (!mounted) return;
      Navigator.pop(context);
      showAppSnack(context, 'شكراً على تقييمك! ❤️', success: true);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('قيّم طلبك من ${widget.order.businessName}', style: t.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => setState(() => _rating = i),
                    iconSize: 40,
                    icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.star),
                  ),
              ],
            ),
          ),
          Text(_labels[_rating]!, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
          const SizedBox(height: 16),
          TextField(
            controller: _comment,
            maxLines: 3,
            maxLength: 300,
            decoration: const InputDecoration(hintText: 'احكيلنا أكتر عن تجربتك (اختياري)'),
          ),
          const SizedBox(height: 8),
          LoadingButton(label: 'ابعت التقييم', loading: _sending, onPressed: _submit),
        ],
      ),
    );
  }
}
