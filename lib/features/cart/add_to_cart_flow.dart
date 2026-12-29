import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import 'cart_controller.dart';

/// Adds to the cart and handles every outcome with the right message,
/// including the one-kitchen-per-order rule. Returns true when added.
Future<bool> addToCartFlow(
  BuildContext context,
  WidgetRef ref, {
  required Product product,
  required Business business,
  Map<String, OptionChoice> choices = const {},
  List<Addon> addons = const [],
  int quantity = 1,
  String note = '',
}) async {
  final cart = ref.read(cartProvider.notifier);
  var result = cart.add(
    product: product,
    business: business,
    choices: choices,
    addons: addons,
    quantity: quantity,
    note: note,
  );

  if (result == AddToCartResult.otherBusiness) {
    final other = ref.read(cartProvider).businessName;
    final replace = await confirmDialog(
      context,
      title: 'بدك تبلّش سلة جديدة؟',
      message: 'سلتك فيها أكل من «$other». بنقدر نوصّل من مطبخ واحد بكل طلب، فإذا كمّلت رح نفضّي السلة ونضيف «${product.name}».',
      confirmLabel: 'فضّي السلة وضيف',
    );
    if (!replace) return false;
    result = cart.add(
      product: product,
      business: business,
      choices: choices,
      addons: addons,
      quantity: quantity,
      note: note,
      replaceCart: true,
    );
  }

  if (!context.mounted) return false;
  switch (result) {
    case AddToCartResult.added:
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('انضاف «${product.name}» للسلة'),
          duration: const Duration(seconds: 2),
          action: SnackBarAction(
            label: 'شوف السلة',
            textColor: const Color(0xFFFFC9A6),
            onPressed: () => context.push(Routes.cart),
          ),
        ),
      );
      return true;
    case AddToCartResult.unavailable:
      showAppSnack(context, 'للأسف «${product.name}» خلص هلأ', error: true);
    case AddToCartResult.notEnoughStock:
      showAppSnack(context, 'باقي ${product.availableQty} بس من «${product.name}»', error: true);
    case AddToCartResult.kitchenPaused:
      showAppSnack(context, '${business.name} موقفين الطلبات هلأ', error: true);
    case AddToCartResult.otherBusiness:
      break;
  }
  return false;
}
