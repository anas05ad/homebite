import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import 'seller_providers.dart';
import 'widgets/image_slot.dart';

class ProductEditorScreen extends ConsumerStatefulWidget {
  const ProductEditorScreen({super.key, this.productId});
  final String? productId;

  @override
  ConsumerState<ProductEditorScreen> createState() => _ProductEditorScreenState();
}

class _ProductEditorScreenState extends ConsumerState<ProductEditorScreen> {
  static const _uuid = Uuid();
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _unit = TextEditingController();
  final _qty = TextEditingController(text: '10');
  final _prep = TextEditingController(text: '45');
  String? _image;
  String? _categoryId;
  bool _available = true;
  List<OptionGroup> _groups = [];
  List<Addon> _addons = [];
  Product? _existing;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final list = ref.read(sellerProductsProvider).value ?? const [];
    _existing = list.where((p) => p.id == widget.productId).firstOrNull;
    final p = _existing;
    final business = ref.read(myBusinessProvider).value;
    _categoryId = business?.categoryIds.firstOrNull;
    if (p != null) {
      _name.text = p.name;
      _description.text = p.description;
      _price.text = Money.amount(p.priceFils);
      _unit.text = p.unitLabel;
      _qty.text = '${p.availableQty}';
      _prep.text = '${p.prepMinutes}';
      _image = p.image;
      _categoryId = p.categoryId;
      _available = p.isAvailable;
      _groups = List.of(p.optionGroups);
      _addons = List.of(p.addons);
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _price, _unit, _qty, _prep]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final business = ref.read(myBusinessProvider).value;
    if (business == null) return;
    if (_categoryId == null) {
      showAppSnack(context, 'اختار التصنيف', error: true);
      return;
    }
    final product = Product(
      id: _existing?.id ?? 'p-${_uuid.v4().substring(0, 10)}',
      businessId: business.id,
      businessName: business.name,
      name: _name.text.trim(),
      description: _description.text.trim(),
      priceFils: Money.parse(_price.text)!,
      image: _image ?? '',
      categoryId: _categoryId!,
      unitLabel: _unit.text.trim(),
      tags: _existing?.tags ?? const [],
      availableQty: int.parse(_qty.text),
      prepMinutes: int.parse(_prep.text),
      isAvailable: _available,
      optionGroups: _groups,
      addons: _addons,
      createdAt: _existing?.createdAt ?? DateTime.now(),
    );
    setState(() => _saving = true);
    try {
      await ref.read(sellerRepositoryProvider).saveProduct(product);
      if (!mounted) return;
      showAppSnack(context, _existing == null ? 'انضاف الصنف للمنيو' : 'حفظنا التعديلات', success: true);
      context.pop();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<({String name, int price})?> _askChoice({required String title, bool allowNegative = true}) async {
    final name = TextEditingController();
    final price = TextEditingController(text: '0');
    final result = await showDialog<({String name, int price})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
            const SizedBox(height: 10),
            TextField(
              controller: price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: InputDecoration(
                labelText: allowNegative ? 'فرق السعر (د.أ)' : 'السعر (د.أ)',
                helperText: allowNegative ? '0 إذا نفس السعر' : null,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              final raw = price.text.trim();
              final neg = raw.startsWith('-');
              final fils = Money.parse(neg ? raw.substring(1) : raw);
              if (name.text.trim().isEmpty || fils == null) return;
              Navigator.pop(ctx, (name: name.text.trim(), price: neg && allowNegative ? -fils : fils));
            },
            child: const Text('ضيف'),
          ),
        ],
      ),
    );
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final t = Theme.of(context).textTheme;
    final digits = [FilteringTextInputFormatter.digitsOnly];

    return Scaffold(
      appBar: AppBar(title: Text(_existing == null ? 'صنف جديد' : 'تعديل الصنف')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [
            ImageSlot(
              label: 'صورة الأكلة\n(صورة واضحة بضو النهار بتفرق كتير)',
              value: _image,
              folder: 'products',
              height: 180,
              onChanged: (v) => setState(() => _image = v),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'اسم الصنف', hintText: 'مثلاً: مقلوبة دجاج'),
              validator: (v) => Validators.requiredField(v, 'اكتب اسم الصنف'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'الوصف', hintText: 'شو المكونات وكيف بتنطبخ؟'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'السعر', suffixText: 'د.أ'),
                    validator: (v) {
                      final f = Money.parse(v ?? '');
                      if (f == null || f <= 0) return 'سعر غير صحيح';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _unit,
                    decoration: const InputDecoration(labelText: 'الوحدة', hintText: 'صحن، كيلو...'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: categories.any((c) => c.id == _categoryId) ? _categoryId : null,
              decoration: const InputDecoration(labelText: 'التصنيف'),
              items: [for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name))],
              onChanged: (v) => setState(() => _categoryId = v),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                    decoration: const InputDecoration(labelText: 'الكمية المتوفرة'),
                    validator: (v) => int.tryParse(v ?? '') == null ? 'مطلوب' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _prep,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                    decoration: const InputDecoration(labelText: 'وقت التحضير', suffixText: 'دقيقة'),
                    validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0 ? 'مطلوب' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _available,
              onChanged: (v) => setState(() => _available = v),
              title: const Text('متوفر للطلب', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('إذا طفيته، الصنف بيختفي من المنيو'),
            ),
            const Divider(height: 30),
            Row(
              children: [
                Expanded(child: Text('خيارات (مثل الحجم)', style: t.titleMedium)),
                TextButton.icon(
                  onPressed: () async {
                    final title = await askText(context,
                        title: 'اسم مجموعة الخيارات', suggestions: const ['الحجم', 'العدد', 'الوزن', 'الطعم']);
                    if (title == null) return;
                    setState(() => _groups = [
                          ..._groups,
                          OptionGroup(id: 'g-${_uuid.v4().substring(0, 6)}', title: title, choices: const []),
                        ]);
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('مجموعة'),
                ),
              ],
            ),
            for (final g in _groups)
              SoftCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(g.title, style: const TextStyle(fontWeight: FontWeight.w800))),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                          onPressed: () => setState(() => _groups = _groups.where((x) => x.id != g.id).toList()),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final c in g.choices)
                          InputChip(
                            label: Text(c.priceDeltaFils == 0 ? c.name : '${c.name} (${c.priceDeltaFils > 0 ? '+' : ''}${Money.format(c.priceDeltaFils)})'),
                            onDeleted: () => setState(() {
                              _groups = [
                                for (final x in _groups)
                                  x.id == g.id
                                      ? OptionGroup(id: x.id, title: x.title, required: x.required,
                                          choices: x.choices.where((y) => y.id != c.id).toList())
                                      : x,
                              ];
                            }),
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('خيار'),
                          onPressed: () async {
                            final r = await _askChoice(title: 'خيار جديد لـ «${g.title}»');
                            if (r == null) return;
                            setState(() {
                              _groups = [
                                for (final x in _groups)
                                  x.id == g.id
                                      ? OptionGroup(id: x.id, title: x.title, required: x.required, choices: [
                                          ...x.choices,
                                          OptionChoice(id: 'ch-${_uuid.v4().substring(0, 6)}', name: r.name, priceDeltaFils: r.price),
                                        ])
                                      : x,
                              ];
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Text('إضافات', style: t.titleMedium)),
                TextButton.icon(
                  onPressed: () async {
                    final r = await _askChoice(title: 'إضافة جديدة', allowNegative: false);
                    if (r == null) return;
                    setState(() => _addons = [
                          ..._addons,
                          Addon(id: 'a-${_uuid.v4().substring(0, 6)}', name: r.name, priceFils: r.price),
                        ]);
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('إضافة'),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final a in _addons)
                  InputChip(
                    label: Text('${a.name} (+${Money.format(a.priceFils)})'),
                    onDeleted: () => setState(() => _addons = _addons.where((x) => x.id != a.id).toList()),
                  ),
              ],
            ),
            const SizedBox(height: 30),
            LoadingButton(label: 'احفظ الصنف', loading: _saving, onPressed: _save),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
