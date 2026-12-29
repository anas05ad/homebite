import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/jordan_areas.dart';
import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../data/services/order_pricing.dart';
import 'seller_providers.dart';
import 'widgets/hours_editor.dart';
import 'widgets/image_slot.dart';

/// Edit the kitchen's public page, hours and delivery coverage.
class SellerStoreTab extends ConsumerStatefulWidget {
  const SellerStoreTab({super.key});

  @override
  ConsumerState<SellerStoreTab> createState() => _SellerStoreTabState();
}

class _SellerStoreTabState extends ConsumerState<SellerStoreTab> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _tagline = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  final _minOrder = TextEditingController();
  String? _logo;
  String? _cover;
  Set<String> _areas = {};
  List<DayHours> _hours = [];
  int _prep = 45;
  String? _loadedId;
  bool _saving = false;

  void _load(Business b) {
    if (_loadedId == b.id) return;
    _loadedId = b.id;
    _name.text = b.name;
    _tagline.text = b.tagline;
    _description.text = b.description;
    _phone.text = Validators.localPhone(b.phone);
    _minOrder.text = Money.amount(b.minOrderFils);
    _logo = b.logo;
    _cover = b.cover;
    _areas = b.deliveryAreas.toSet();
    _hours = b.hours.isEmpty ? DayHours.standard() : b.hours;
    _prep = b.prepMinutes;
  }

  @override
  void dispose() {
    for (final c in [_name, _tagline, _description, _phone, _minOrder]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(Business b) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(sellerRepositoryProvider).updateBusiness(b.copyWith(
            name: _name.text.trim(),
            tagline: _tagline.text.trim(),
            description: _description.text.trim(),
            phone: Validators.normalizeJordanPhone(_phone.text),
            minOrderFils: Money.parse(_minOrder.text),
            logo: _logo,
            cover: _cover,
            deliveryAreas: _areas.toList(),
            hours: _hours,
            prepMinutes: _prep,
          ));
      if (mounted) showAppSnack(context, 'حفظنا معلومات المطبخ', success: true);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = ref.watch(myBusinessProvider).value;
    if (b == null) return const LoadingView();
    _load(b);
    final settings = ref.watch(settingsProvider).value ?? const PlatformSettings();
    final t = Theme.of(context).textTheme;

    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          SoftCard(
            color: b.isAcceptingOrders ? AppColors.successSoft : AppColors.errorSoft,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: b.isAcceptingOrders,
              onChanged: (v) => ref.read(sellerRepositoryProvider).setAcceptingOrders(b.id, v),
              title: Text(b.isAcceptingOrders ? 'المطبخ بستقبل طلبات' : 'الطلبات موقفة مؤقتاً',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('وقّف الطلبات إذا انشغلت أو خلصت الكميات، والزبائن رح يشوفوا إنك موقف مؤقتاً.'),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.push(Routes.business(b.id)),
            icon: const Icon(Icons.visibility_outlined),
            label: const Text('شوف صفحتي متل الزبون'),
          ),
          const SizedBox(height: 20),
          Text('الصور', style: t.titleMedium),
          const SizedBox(height: 8),
          ImageSlot(label: 'صورة الغلاف', value: _cover, folder: 'businesses', onChanged: (v) => setState(() => _cover = v)),
          const SizedBox(height: 10),
          ImageSlot(
            label: 'الشعار',
            value: _logo,
            folder: 'businesses',
            height: 90,
            width: 90,
            circle: true,
            onChanged: (v) => setState(() => _logo = v),
          ),
          const SizedBox(height: 20),
          Text('المعلومات', style: t.titleMedium),
          const SizedBox(height: 8),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'اسم المطبخ'),
            validator: (v) => Validators.requiredField(v),
          ),
          const SizedBox(height: 10),
          TextFormField(controller: _tagline, decoration: const InputDecoration(labelText: 'جملة قصيرة')),
          const SizedBox(height: 10),
          TextFormField(controller: _description, maxLines: 3, decoration: const InputDecoration(labelText: 'الوصف')),
          const SizedBox(height: 10),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'رقم التلفون'),
            validator: Validators.phone,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _minOrder,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'أقل قيمة للطلب', suffixText: 'د.أ'),
            validator: (v) => Money.parse(v ?? '') == null ? 'رقم غير صحيح' : null,
          ),
          const SizedBox(height: 14),
          Text('وقت التحضير: $_prep دقيقة', style: t.titleSmall),
          Slider(
            value: _prep.toDouble().clamp(15, 240),
            min: 15,
            max: 240,
            divisions: 15,
            label: '$_prep',
            onChanged: (v) => setState(() => _prep = v.round()),
          ),
          InfoPill(
            icon: Icons.delivery_dining_rounded,
            label: 'رسوم التوصيل: ${Money.format(OrderPricing.deliveryFee(b, settings, 0))} (بتحددها الإدارة)',
          ),
          const SizedBox(height: 20),
          Text('مناطق التوصيل', style: t.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in JordanAreas.all)
                FilterChip(
                  label: Text(a.name),
                  selected: _areas.contains(a.name),
                  onSelected: (v) => setState(() => v ? _areas.add(a.name) : _areas.remove(a.name)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text('ساعات العمل', style: t.titleMedium),
          const SizedBox(height: 8),
          SoftCard(child: HoursEditor(hours: _hours, onChanged: (h) => setState(() => _hours = h))),
          const SizedBox(height: 24),
          LoadingButton(label: 'احفظ التعديلات', loading: _saving, onPressed: () => _save(b)),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
