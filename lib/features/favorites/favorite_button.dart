import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/feedback.dart';
import 'favorites_controller.dart';

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton.business(this.id, {super.key, this.onImage = false}) : isBusiness = true;
  const FavoriteButton.product(this.id, {super.key, this.onImage = false}) : isBusiness = false;

  final String id;
  final bool isBusiness;
  final bool onImage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(favoritesProvider).value;
    final active = isBusiness ? (favs?.businesses.contains(id) ?? false) : (favs?.products.contains(id) ?? false);

    Future<void> toggle() async {
      final c = ref.read(favoritesControllerProvider);
      final ok = isBusiness ? await c.toggleBusiness(id) : await c.toggleProduct(id);
      if (!ok && context.mounted) {
        showAppSnack(context, 'سجّل دخولك عشان تحفظ المفضلة');
        context.push(Routes.loginFrom(GoRouterState.of(context).uri.toString()));
      }
    }

    final icon = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
      child: Icon(
        active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        key: ValueKey(active),
        color: active ? AppColors.error : (onImage ? AppColors.text : AppColors.textMuted),
        size: 22,
      ),
    );

    if (!onImage) return IconButton(onPressed: toggle, icon: icon, tooltip: 'المفضلة');
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: toggle,
        child: Padding(padding: const EdgeInsets.all(8), child: icon),
      ),
    );
  }
}
