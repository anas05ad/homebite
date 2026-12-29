import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/jordan_areas.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/geo.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../home/delivery_location_controller.dart';
import 'addresses_screen.dart';

class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({super.key, this.addressId});
  final String? addressId;

  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  final _form = GlobalKey<FormState>();
  final _street = TextEditingController();
  final _building = TextEditingController();
  final _floor = TextEditingController();
  final _details = TextEditingController();
  final _customLabel = TextEditingController();
  String _label = 'البيت';
  String _area = JordanAreas.defaultArea.name;
  double? _lat;
  double? _lng;
  bool _saving = false;
  bool _locating = false;
  Address? _editing;

  static const _labels = ['البيت', 'الشغل', 'بيت الأهل', 'غير'];

  @override
  void initState() {
    super.initState();
    _area = ref.read(deliveryLocationProvider).area;
    final list = ref.read(myAddressesProvider).value ?? const [];
    _editing = list.where((a) => a.id == widget.addressId).firstOrNull;
    final e = _editing;
    if (e != null) {
      _label = _labels.contains(e.label) ? e.label : 'غير';
      if (_label == 'غير') _customLabel.text = e.label;
      _area = e.area;
      _street.text = e.street;
      _building.text = e.building;
      _floor.text = e.floor;
      _details.text = e.details;
      _lat = e.lat;
      _lng = e.lng;
    }
  }

  @override
  void dispose() {
    for (final c in [_street, _building, _floor, _details, _customLabel]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final pos = await ref.read(locationServiceProvider).currentPosition();
      final area = Geo.nearestArea(pos.lat, pos.lng);
      setState(() {
        _lat = pos.lat;
        _lng = pos.lng;
        _area = area.name;
      });
      if (mounted) showAppSnack(context, 'حددنا موقعك: ${area.name}', success: true);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final areaInfo = JordanAreas.byName(_area) ?? JordanAreas.defaultArea;
    final address = Address(
      id: _editing?.id ?? 'addr-${const Uuid().v4().substring(0, 8)}',
      label: _label == 'غير' ? (_customLabel.text.trim().isEmpty ? 'عنوان' : _customLabel.text.trim()) : _label,
      area: _area,
      street: _street.text.trim(),
      building: _building.text.trim(),
      floor: _floor.text.trim(),
      details: _details.text.trim(),
      lat: _lat ?? areaInfo.lat,
      lng: _lng ?? areaInfo.lng,
    );
    setState(() => _saving = true);
    try {
      await ref.read(userDataRepositoryProvider).saveAddress(user.id, address);
      await ref.read(deliveryLocationProvider.notifier).set(DeliveryLocation.fromAddress(address));
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(_editing == null ? 'عنوان جديد' : 'تعديل العنوان')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [
            OutlinedButton.icon(
              onPressed: _locating ? null : _locate,
              icon: _locating
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.my_location_rounded, color: AppColors.primary),
              label: Text(_lat == null ? 'حدد موقعي تلقائياً' : 'تم تحديد الموقع ✓'),
            ),
            const SizedBox(height: 18),
            Text('اسم العنوان', style: t.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final l in _labels)
                  ChoiceChip(label: Text(l), selected: _label == l, onSelected: (_) => setState(() => _label = l)),
              ],
            ),
            if (_label == 'غير') ...[
              const SizedBox(height: 10),
              TextFormField(controller: _customLabel, decoration: const InputDecoration(hintText: 'مثلاً: بيت خالتي')),
            ],
            const SizedBox(height: 18),
            Text('المنطقة', style: t.titleSmall),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _area,
              items: [for (final a in JordanAreas.all) DropdownMenuItem(value: a.name, child: Text(a.fullName))],
              onChanged: (v) => setState(() {
                _area = v ?? _area;
                _lat = null;
                _lng = null;
              }),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _street,
              decoration: const InputDecoration(labelText: 'الشارع', hintText: 'مثلاً: شارع المدينة المنورة'),
              validator: (v) => Validators.requiredField(v, 'اكتب اسم الشارع'),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _building,
                    decoration: const InputDecoration(labelText: 'رقم العمارة'),
                    validator: (v) => Validators.requiredField(v, 'مطلوب'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(controller: _floor, decoration: const InputDecoration(labelText: 'الطابق')),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _details,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'علامة مميزة (اختياري)',
                hintText: 'مثلاً: جنب مسجد أبو بكر، البوابة السودا',
              ),
            ),
            const SizedBox(height: 28),
            LoadingButton(label: 'احفظ العنوان', loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
