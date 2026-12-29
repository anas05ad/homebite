import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/repositories/repositories.dart';
import '../cart/cart_controller.dart';
import '../home/delivery_location_controller.dart';
import '../profile/addresses_screen.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _notes = TextEditingController();
  String? _addressId;
  PaymentMethod _payment = PaymentMethod.cash;
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _phone.text = user == null || user.phone.isEmpty ? '' : Validators.localPhone(user.phone);
    _addressId = ref.read(deliveryLocationProvider).addressId;
  }

  @override
  void dispose() {
    _phone.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _place(List<Address> addresses, CartSummary summary) async {
    if (!_form.currentState!.validate()) return;
    final address = addresses.where((a) => a.id == _addressId).firstOrNull;
    if (address == null) {
      showAppSnack(context, 'اختار عنوان التوصيل', error: true);
      return;
    }
    final user = ref.read(currentUserProvider)!;
    final cart = ref.read(cartProvider);
    setState(() => _placing = true);
    try {
      final order = await ref.read(orderRepositoryProvider).placeOrder(OrderDraft(
            customer: user,
            customerPhone: Validators.normalizeJordanPhone(_phone.text)!,
            businessId: cart.businessId!,
            items: cart.items,
            address: address,
            deliveryNotes: _notes.text.trim(),
            paymentMethod: _payment,
            promoCode: summary.promoError == null ? cart.promotion?.code : null,
          ));
      ref.read(cartProvider.notifier).clear();
      if (mounted) context.go(Routes.orderSuccess(order.id));
    } catch (e) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('ما قدرنا نكمّل الطلب'),
            content: Text(e.toString(), style: const TextStyle(height: 1.6)),
            actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('تمام'))],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(cartSummaryProvider);
    final addresses = ref.watch(myAddressesProvider).value ?? const [];
    final t = Theme.of(context).textTheme;

    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('الدفع')),
        body: EmptyState(
          icon: Icons.shopping_bag_outlined,
          title: 'سلتك فاضية',
          actionLabel: 'رجوع للرئيسية',
          onAction: () => context.go(Routes.home),
        ),
      );
    }
    if (_addressId == null && addresses.isNotEmpty) {
      _addressId = addresses.first.id;
    }
    final selected = addresses.where((a) => a.id == _addressId).firstOrNull;
    final outOfArea = selected != null && !summary.business.deliversTo(selected.area);
    final cart = ref.watch(cartProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('تأكيد الطلب')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [
            Row(
              children: [
                Expanded(child: Text('عنوان التوصيل', style: t.titleMedium)),
                TextButton.icon(
                  onPressed: () => context.push(Routes.editAddress()),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('عنوان جديد'),
                ),
              ],
            ),
            if (addresses.isEmpty)
              SoftCard(
                onTap: () => context.push(Routes.editAddress()),
                child: const Row(
                  children: [
                    Icon(Icons.add_location_alt_outlined, color: AppColors.primary),
                    SizedBox(width: 10),
                    Expanded(child: Text('ضيف عنوانك عشان نعرف وين نوصّل', style: TextStyle(fontWeight: FontWeight.w700))),
                  ],
                ),
              )
            else
              RadioGroup<String>(
                groupValue: _addressId,
                onChanged: (v) => setState(() => _addressId = v),
                child: Column(
                  children: [
                    for (final a in addresses)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: a.id == _addressId ? AppColors.cream : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: a.id == _addressId ? AppColors.primary : AppColors.border),
                          ),
                          child: RadioListTile<String>(
                            value: a.id,
                            activeColor: AppColors.primary,
                            title: Text(a.label, style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text(a.summary),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (outOfArea)
              Text('${summary.business.name} ما بوصّل لـ ${selected.area}. اختار عنوان ثاني.',
                  style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            Text('رقم الموبايل للتواصل', style: t.titleMedium),
            const SizedBox(height: 8),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              validator: Validators.phone,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.phone_outlined), hintText: '07X XXX XXXX'),
            ),
            const SizedBox(height: 18),
            Text('تعليمات التوصيل', style: t.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'مثلاً: رن الجرس مرة وحدة، أو اترك الطلب عند الحارس'),
            ),
            const SizedBox(height: 18),
            Text('طريقة الدفع', style: t.titleMedium),
            const SizedBox(height: 8),
            RadioGroup<PaymentMethod>(
              groupValue: _payment,
              onChanged: (v) => setState(() => _payment = v ?? PaymentMethod.cash),
              child: Column(
                children: [
                  _PaymentTile(
                    method: PaymentMethod.cash,
                    selected: _payment == PaymentMethod.cash,
                    icon: Icons.payments_outlined,
                    subtitle: 'ادفع للمندوب لما يوصلك الطلب',
                  ),
                  const SizedBox(height: 8),
                  const _PaymentTile(
                    method: PaymentMethod.online,
                    selected: false,
                    enabled: false,
                    icon: Icons.credit_card_rounded,
                    subtitle: 'قريباً: بطاقات، CliQ ومحافظ إلكترونية',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('ملخّص الطلب', style: t.titleMedium),
            const SizedBox(height: 8),
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(summary.business.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  const Divider(height: 20),
                  for (final i in cart.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${i.quantity}×  ', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                          Expanded(child: Text(i.name)),
                          Text(Money.format(i.lineTotalFils)),
                        ],
                      ),
                    ),
                  const Divider(height: 20),
                  _Line('المجموع', Money.format(summary.subtotalFils)),
                  _Line('التوصيل', summary.deliveryFeeFils == 0 ? 'مجاني' : Money.format(summary.deliveryFeeFils)),
                  if (summary.discountFils > 0) _Line('الخصم', '- ${Money.format(summary.discountFils)}'),
                  const SizedBox(height: 4),
                  _Line('المجموع الكلي', Money.format(summary.totalFils), bold: true),
                ],
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: LoadingButton(
            label: 'أكّد الطلب • ${Money.format(summary.totalFils)}',
            loading: _placing,
            onPressed: outOfArea || addresses.isEmpty ? null : () => _place(addresses, summary),
          ),
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.method,
    required this.selected,
    required this.icon,
    required this.subtitle,
    this.enabled = true,
  });

  final PaymentMethod method;
  final bool selected;
  final bool enabled;
  final IconData icon;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.cream : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
        ),
        child: RadioListTile<PaymentMethod>(
          value: method,
          enabled: enabled,
          activeColor: AppColors.primary,
          secondary: Icon(icon, color: enabled ? AppColors.primary : AppColors.textHint),
          title: Text(method.label, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(subtitle),
        ),
      );
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
            Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600, fontSize: bold ? 17 : 14)),
          ],
        ),
      );
}
