import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../theme/app_colors.dart';

extension OrderStatusUi on OrderStatus {
  IconData get icon => switch (this) {
        OrderStatus.pending => Icons.hourglass_top_rounded,
        OrderStatus.accepted => Icons.thumb_up_alt_rounded,
        OrderStatus.preparing => Icons.soup_kitchen_rounded,
        OrderStatus.readyForPickup => Icons.shopping_bag_rounded,
        OrderStatus.onTheWay => Icons.delivery_dining_rounded,
        OrderStatus.delivered => Icons.check_circle_rounded,
        OrderStatus.cancelled => Icons.cancel_rounded,
      };

  Color get color => switch (this) {
        OrderStatus.pending => AppColors.warning,
        OrderStatus.accepted => AppColors.info,
        OrderStatus.preparing => AppColors.primary,
        OrderStatus.readyForPickup => AppColors.primaryDark,
        OrderStatus.onTheWay => AppColors.info,
        OrderStatus.delivered => AppColors.success,
        OrderStatus.cancelled => AppColors.error,
      };
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 15, color: status.color),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(color: status.color, fontWeight: FontWeight.w800, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
