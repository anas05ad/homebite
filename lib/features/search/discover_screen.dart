import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/jordan_areas.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../businesses/widgets/business_cards.dart';
import '../products/widgets/product_cards.dart';
import 'search_controller.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key, this.categoryId, this.query, this.focusSearch = false, this.showKitchens = false});

  final String? categoryId;
  final String? query;
  final bool focusSearch;
  final bool showKitchens;

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this);
  final _search = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyRouteParams());
  }

  @override
  void didUpdateWidget(covariant DiscoverScreen old) {
    super.didUpdateWidget(old);
    if (old.categoryId != widget.categoryId ||
        old.query != widget.query ||
        old.focusSearch != widget.focusSearch ||
        old.showKitchens != widget.showKitchens) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyRouteParams());
    }
  }

  void _applyRouteParams() {
    if (!mounted) return;
    final c = ref.read(searchFiltersProvider.notifier);
    if (widget.categoryId != null) c.setCategory(widget.categoryId);
    if (widget.query != null) {
      _search.text = widget.query!;
      c.setQuery(widget.query!);
    }
    if (widget.focusSearch) _focus.requestFocus();
    if (widget.showKitchens) _tabs.animateTo(1);
  }

  void _onQuery(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      ref.read(searchFiltersProvider.notifier).setQuery(v);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabs.dispose();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(searchFiltersProvider);
    final results = ref.watch(searchResultsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final controller = ref.read(searchFiltersProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('اكتشف'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 10),
            child: TextField(
              controller: _search,
              focusNode: _focus,
              textInputAction: TextInputAction.search,
              onChanged: (v) {
                setState(() {});
                _onQuery(v);
              },
              decoration: InputDecoration(
                hintText: 'شو نفسك تاكل اليوم؟',
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          controller.setQuery('');
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              children: [
                _Chip(label: 'الكل', selected: filters.categoryId == null, onTap: () => controller.setCategory(null)),
                for (final c in categories)
                  _Chip(
                    label: c.name,
                    selected: filters.categoryId == c.id,
                    onTap: () => controller.setCategory(filters.categoryId == c.id ? null : c.id),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ActionChip(
                    avatar: Badge2(
                      count: filters.extraFilterCount,
                      child: const Icon(Icons.tune_rounded, size: 18, color: AppColors.text),
                    ),
                    label: const Text('فلترة'),
                    onPressed: () => _openFilters(context),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: FilterChip(
                    label: const Text('بستقبل طلبات هلأ'),
                    selected: filters.acceptingOnly,
                    onSelected: controller.setAcceptingOnly,
                  ),
                ),
                for (final s in SortBy.values.skip(1))
                  _Chip(
                    label: s.label,
                    selected: filters.sort == s,
                    small: true,
                    onTap: () => controller.setSort(filters.sort == s ? SortBy.recommended : s),
                  ),
              ],
            ),
          ),
          TabBar(
            controller: _tabs,
            tabs: [
              Tab(text: 'الأكلات (${results.value?.products.length ?? 0})'),
              Tab(text: 'المطابخ (${results.value?.businesses.length ?? 0})'),
            ],
          ),
          Expanded(
            child: results.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(businessesProvider)),
              data: (r) => TabBarView(
                controller: _tabs,
                children: [
                  r.products.isEmpty
                      ? const _NoResults()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 24),
                          itemCount: r.products.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (_, i) => ProductTile(r.products[i], showBusiness: true),
                        ),
                  r.businesses.isEmpty
                      ? const _NoResults()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 24),
                          itemCount: r.businesses.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (_, i) => BusinessTile(r.businesses[i]),
                        ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openFilters(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final f = ref.watch(searchFiltersProvider);
          final c = ref.read(searchFiltersProvider.notifier);
          final cuisines = ref.watch(cuisineTagsProvider);
          final t = Theme.of(ctx).textTheme;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('فلترة النتائج', style: t.titleLarge)),
                      TextButton(onPressed: c.clearExtras, child: const Text('مسح الكل')),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: f.acceptingOnly,
                    onChanged: c.setAcceptingOnly,
                    title: const Text('المطابخ اللي بتستقبل طلبات هلأ', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 8),
                  Text('نوع الأكل', style: t.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final cu in cuisines)
                        ChoiceChip(
                          label: Text(cu),
                          selected: f.cuisine == cu,
                          onSelected: (_) => c.setCuisine(f.cuisine == cu ? null : cu),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('بوصّل لمنطقة', style: t.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in JordanAreas.all)
                        ChoiceChip(
                          label: Text(a.name),
                          selected: f.area == a.name,
                          onSelected: (_) => c.setArea(f.area == a.name ? null : a.name),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('اعرض النتائج')),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap, this.small = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool small;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          label: Text(label, style: TextStyle(fontSize: small ? 13 : 14)),
          selected: selected,
          onSelected: (_) => onTap(),
          selectedColor: AppColors.primary,
          labelStyle: TextStyle(
            color: selected ? Colors.white : AppColors.text,
            fontWeight: FontWeight.w700,
            fontFamily: AppTheme.fontFamily,
          ),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
        ),
      );
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) => const EmptyState(
        icon: Icons.search_off_rounded,
        title: 'ما لقينا إشي',
        message: 'جرّب كلمة ثانية أو شيل بعض الفلاتر.',
      );
}
