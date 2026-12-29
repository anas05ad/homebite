import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import 'cart_controller.dart';

/// Floating "view cart" bar shown at the bottom of a kitchen's page.
class CartBar extends ConsumerWidget {
  const CartBar({super.key, this.onlyForBusinessId});

  final String? onlyForBusinessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final visible = !cart.isEmpty && (onlyForBusinessId == null || cart.businessId == onlyForBusinessId);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (child, a) => SizeTransition(sizeFactor: a, child: child),
      child: !visible
          ? const SizedBox.shrink()
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Material(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                  elevation: 6,
                  shadowColor: AppColors.primary.withValues(alpha: 0.4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.push(Routes.cart),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text('${cart.count}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text('شوف السلة',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                          ),
                          Text(Money.format(cart.subtotalFils),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
