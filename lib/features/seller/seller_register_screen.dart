import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/jordan_areas.dart';
import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import 'seller_providers.dart';
import 'widgets/hours_editor.dart';
import 'widgets/image_slot.dart';

const cuisinePresets = ['أردني', 'طبخ بيتي', 'شعبي', 'شامي', 'ولائم', 'مشاوي', 'مخبوزات', 'فطور', 'حلويات شرقية', 'حلويات غربية', 'كيك', 'مناسبات', 'صحي', 'نباتي', 'مونة', 'بلدي'];

/// Multi-step business registration (also used to fix a rejected request).
class SellerRegisterScreen extends ConsumerStatefulWidget {
  const SellerRegisterScreen({super.key});

  @override
  ConsumerState<SellerRegisterScreen> createState() => _SellerRegisterScreenState();
}

class _SellerRegisterScreenState extends ConsumerState<SellerRegisterScreen> {
  final _forms = List.generate(3, (_) => GlobalKey<FormState>());
  int _step = 0;
  bool _submitting = false;

  final _name = TextEditingController();
  final _tagline = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  final _minOrder = TextEditingController(text: '4');
  String? _logo;
  String? _cover;
  final Set<String> _categories = {};
  final Set<String> _cuisines = {};
  String _area = JordanAreas.defaultArea.name;
  final Set<String> _deliveryAreas = {};
  int _prep = 45;
  List<DayHours> _hours = DayHours.standard();
  String? _idDoc;
  String? _healthDoc;
  bool _terms = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _phone.text = user == null || user.phone.isEmpty ? '' : Validators.localPhone(user.phone);
    final b = ref.read(myBusinessProvider).value;
    if (b != null) {
      _name.text = b.name;
      _tagline.text = b.tagline;
      _description.text = b.description;
      _phone.text = Validators.localPhone(b.phone);
      _minOrder.text = Money.amount(b.minOrderFils);
      _logo = b.logo;
      _cover = b.cover;
      _categories.addAll(b.categoryIds);
      _cuisines.addAll(b.cuisineTags);
      _area = b.area;
      _deliveryAreas.addAll(b.deliveryAreas);
      _prep = b.prepMinutes;
      if (b.hours.isNotEmpty) _hours = b.hours;
      if (b.verificationDocs.isNotEmpty) _idDoc = b.verificationDocs.first;
      if (b.verificationDocs.length > 1) _healthDoc = b.verificationDocs[1];
      _terms = true;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _tagline, _description, _phone, _minOrder]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validateStep() {
    if (_step < 3 && !(_forms[_step].currentState?.validate() ?? true)) return false;
    if (_step == 1 && _categories.isEmpty) {
      showAppSnack(context, 'اختار تصنيف واحد على الأقل', error: true);
      return false;
    }
    if (_step == 2 && _deliveryAreas.isEmpty) {
      showAppSnack(context, 'اختار منطقة توصيل وحدة على الأقل', error: true);
      return false;
    }
    if (_step == 4) {
      if (_idDoc == null) {
        showAppSnack(context, 'ارفع صورة الهوية', error: true);
        return false;
      }
      if (!_terms) {
        showAppSnack(context, 'لازم توافق على شروط البيع', error: true);
        return false;
      }
    }
    return true;
  }

  Future<void> _submit() async {
    if (!_validateStep()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final existing = ref.read(myBusinessProvider).value;
    final area = JordanAreas.byName(_area) ?? JordanAreas.defaultArea;
    final business = Business(
      id: existing?.id ?? 'new',
      ownerId: user.id,
      name: _name.text.trim(),
      tagline: _tagline.text.trim(),
      description: _description.text.trim(),
      logo: _logo ?? '',
      cover: _cover ?? '',
      categoryIds: _categories.toList(),
      cuisineTags: _cuisines.toList(),
      area: _area,
      lat: area.lat,
      lng: area.lng,
      deliveryAreas: {_area, ..._deliveryAreas}.toList(),
      prepMinutes: _prep,
      minOrderFils: Money.parse(_minOrder.text) ?? 0,
      phone: Validators.normalizeJordanPhone(_phone.text)!,
      isAcceptingOrders: true,
      verificationDocs: [?_idDoc, ?_healthDoc],
      hours: _hours,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    setState(() => _submitting = true);
    try {
      await ref.read(sellerRepositoryProvider).registerBusiness(business);
      if (!mounted) return;
      showAppSnack(context, 'وصلنا طلبك! رح نراجعه ونرد عليك قريب.', success: true);
      context.go(Routes.seller);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final t = Theme.of(context).textTheme;

    final steps = <Step>[
      Step(
        title: const Text('معلومات المطبخ'),
        isActive: _step >= 0,
        state: _step > 0 ? StepState.complete : StepState.indexed,
        content: Form(
          key: _forms[0],
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'اسم المطبخ', hintText: 'مثلاً: مطبخ أم محمد'),
                validator: (v) => Validators.requiredField(v, 'اكتب اسم المطبخ'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tagline,
                decoration: const InputDecoration(labelText: 'جملة قصيرة', hintText: 'مثلاً: طبخ بيتي على أصوله'),
                validator: (v) => Validators.requiredField(v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'احكي عن مطبخك', hintText: 'شو بتطبخي، ومن وين المكونات...'),
                validator: (v) => (v == null || v.trim().length < 20) ? 'اكتب وصف أطول شوي (20 حرف على الأقل)' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'رقم تلفون المطبخ'),
                validator: Validators.phone,
              ),
            ],
          ),
        ),
      ),
      Step(
        title: const Text('الصور والتصنيف'),
        isActive: _step >= 1,
        state: _step > 1 ? StepState.complete : StepState.indexed,
        content: Form(
          key: _forms[1],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ImageSlot(label: 'صورة الغلاف\n(صورة حلوة لأكلك)', value: _cover, folder: 'businesses', onChanged: (v) => setState(() => _cover = v)),
              const SizedBox(height: 12),
              Row(
                children: [
                  ImageSlot(
                    label: 'الشعار',
                    value: _logo,
                    folder: 'businesses',
                    height: 90,
                    width: 90,
                    circle: true,
                    onChanged: (v) => setState(() => _logo = v),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text('الصور اختيارية هلأ، بس المطابخ اللي إلها صور بتجيها طلبات أكتر.', style: t.bodySmall)),
                ],
              ),
              const SizedBox(height: 18),
              Text('شو بتطبخي؟', style: t.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in categories)
                    FilterChip(
                      label: Text(c.name),
                      selected: _categories.contains(c.id),
                      onSelected: (v) => setState(() => v ? _categories.add(c.id) : _categories.remove(c.id)),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text('نوع الأكل', style: t.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in cuisinePresets)
                    FilterChip(
                      label: Text(c),
                      selected: _cuisines.contains(c),
                      onSelected: (v) => setState(() => v ? _cuisines.add(c) : _cuisines.remove(c)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      Step(
        title: const Text('التوصيل'),
        isActive: _step >= 2,
        state: _step > 2 ? StepState.complete : StepState.indexed,
        content: Form(
          key: _forms[2],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _area,
                decoration: const InputDecoration(labelText: 'منطقة المطبخ'),
                items: [for (final a in JordanAreas.all) DropdownMenuItem(value: a.name, child: Text(a.fullName))],
                onChanged: (v) => setState(() => _area = v ?? _area),
              ),
              const SizedBox(height: 14),
              Text('بتوصّلي لوين؟', style: t.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in JordanAreas.all)
                    FilterChip(
                      label: Text(a.name),
                      selected: _deliveryAreas.contains(a.name),
                      onSelected: (v) => setState(() => v ? _deliveryAreas.add(a.name) : _deliveryAreas.remove(a.name)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _minOrder,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'أقل قيمة للطلب', suffixText: 'د.أ'),
                validator: (v) => Money.parse(v ?? '') == null ? 'اكتب رقم صحيح' : null,
              ),
              const SizedBox(height: 16),
              Text('وقت التحضير المعتاد: $_prep دقيقة', style: t.titleSmall),
              Slider(
                value: _prep.toDouble(),
                min: 15,
                max: 240,
                divisions: 15,
                label: '$_prep د',
                onChanged: (v) => setState(() => _prep = v.round()),
              ),
            ],
          ),
        ),
      ),
      Step(
        title: const Text('ساعات العمل'),
        isActive: _step >= 3,
        state: _step > 3 ? StepState.complete : StepState.indexed,
        content: HoursEditor(hours: _hours, onChanged: (h) => setState(() => _hours = h)),
      ),
      Step(
        title: const Text('التوثيق'),
        isActive: _step >= 4,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('عشان نحافظ على ثقة الزبائن، بنحتاج نتأكد من هويتك ومن نظافة المطبخ.', style: t.bodyMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ImageSlot(
                    label: 'صورة الهوية\n(مطلوب)',
                    value: _idDoc,
                    folder: 'verification',
                    height: 110,
                    onChanged: (v) => setState(() => _idDoc = v),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ImageSlot(
                    label: 'شهادة صحية\n(اختياري)',
                    value: _healthDoc,
                    folder: 'verification',
                    height: 110,
                    onChanged: (v) => setState(() => _healthDoc = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _terms,
              activeColor: AppColors.primary,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (v) => setState(() => _terms = v ?? false),
              title: const Text('بتعهد إني بحضّر الأكل بمطبخ نظيف وبمكونات طازة، وموافق على شروط البيع بهوم بايت.'),
            ),
          ],
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('تسجيل المطبخ')),
      body: Stepper(
        currentStep: _step,
        onStepTapped: (i) {
          if (i < _step) setState(() => _step = i);
        },
        onStepContinue: () {
          if (_step == steps.length - 1) {
            _submit();
          } else if (_validateStep()) {
            setState(() => _step++);
          }
        },
        onStepCancel: _step == 0 ? null : () => setState(() => _step--),
        controlsBuilder: (context, details) => Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _submitting ? null : details.onStepContinue,
                  child: _submitting
                      ? const SizedBox(
                          width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_step == steps.length - 1 ? 'ابعت الطلب للمراجعة' : 'التالي'),
                ),
              ),
              if (_step > 0) ...[
                const SizedBox(width: 10),
                OutlinedButton(onPressed: details.onStepCancel, child: const Text('رجوع')),
              ],
            ],
          ),
        ),
        steps: steps,
      ),
    );
  }
}
