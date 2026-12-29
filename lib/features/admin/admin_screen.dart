import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/money.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';

final _allBusinessesProvider =
    StreamProvider<List<Business>>((ref) => ref.watch(adminRepositoryProvider).watchAllBusinesses());
final _statsProvider = StreamProvider((ref) => ref.watch(adminRepositoryProvider).watchStats());

/// Admin: approve or reject kitchens (business rule 9) and set the
/// platform delivery fee (rule 10).
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(_allBusinessesProvider);
    final pending = (all.value ?? const []).where((b) => b.status == BusinessStatus.pending).toList();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('لوحة الإدارة'),
          bottom: TabBar(tabs: [
            Tab(text: 'للمراجعة (${pending.length})'),
            const Tab(text: 'كل المطابخ'),
            const Tab(text: 'الإعدادات'),
          ]),
        ),
        body: all.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(error: e),
          data: (list) => TabBarView(
            children: [
              pending.isEmpty
                  ? const EmptyState(icon: Icons.task_alt_rounded, title: 'ما في طلبات تسجيل جديدة')
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.page),
                      itemCount: pending.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _ReviewCard(business: pending[i]),
                    ),
              ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.page),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _BusinessRow(business: list[i]),
              ),
              const _Settings(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard({required this.business});
  final Business business;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = business;
    final t = Theme.of(context).textTheme;
    final repo = ref.read(adminRepositoryProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppImage(b.logo, width: 56, height: 56, radius: BorderRadius.circular(14)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.name, style: t.titleMedium),
                    Text('${b.area} • ${Validators.localPhone(b.phone)}', style: t.bodySmall),
                    Text('قدّم ${AppDate.relative(b.createdAt)}', style: t.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(b.description, style: t.bodyMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final id in b.categoryIds)
                InfoPill(icon: Icons.restaurant_rounded, label: categories.where((c) => c.id == id).firstOrNull?.name ?? id),
            ],
          ),
          const SizedBox(height: 10),
          Text('الوثائق', style: t.titleSmall),
          const SizedBox(height: 6),
          if (b.verificationDocs.isEmpty)
            const Text('ما في وثائق مرفوعة', style: TextStyle(color: AppColors.error))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in b.verificationDocs)
                  d.contains('/') ? _DocThumb(path: d) : InfoPill(icon: Icons.description_outlined, label: d),
              ],
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                  onPressed: () async {
                    final reason = await askText(context,
                        title: 'سبب الرفض',
                        suggestions: const ['الوثائق مش واضحة', 'المعلومات ناقصة', 'صور الأكل مش مناسبة'],
                        confirmLabel: 'ارفض');
                    if (reason == null) return;
                    try {
                      await repo.rejectBusiness(b.id, reason);
                    } catch (e) {
                      if (context.mounted) showErrorSnack(context, e);
                    }
                  },
                  child: const Text('ارفض'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                  onPressed: () async {
                    try {
                      await repo.approveBusiness(b.id);
                      if (context.mounted) showAppSnack(context, 'تم تفعيل ${b.name}', success: true);
                    } catch (e) {
                      if (context.mounted) showErrorSnack(context, e);
                    }
                  },
                  child: const Text('وافق'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BusinessRow extends ConsumerWidget {
  const _BusinessRow({required this.business});
  final Business business;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = business;
    final color = switch (b.status) {
      BusinessStatus.approved => AppColors.success,
      BusinessStatus.pending => AppColors.warning,
      _ => AppColors.error,
    };
    return SoftCard(
      padding: const EdgeInsets.all(10),
      onTap: () => context.push(Routes.business(b.id)),
      child: Row(
        children: [
          AppImage(b.logo, width: 48, height: 48, radius: BorderRadius.circular(12)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('${b.area} • ${b.ordersCount} طلب • ⭐ ${b.rating.toStringAsFixed(1)}',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          InfoPill(icon: Icons.circle, label: b.status.label, color: color, background: color.withValues(alpha: 0.1)),
          PopupMenuButton<String>(
            onSelected: (v) async {
              final repo = ref.read(adminRepositoryProvider);
              try {
                if (v == 'approve') await repo.approveBusiness(b.id);
                if (v == 'suspend') await repo.suspendBusiness(b.id);
              } catch (e) {
                if (context.mounted) showErrorSnack(context, e);
              }
            },
            itemBuilder: (_) => [
              if (b.status != BusinessStatus.approved) const PopupMenuItem(value: 'approve', child: Text('فعّل')),
              if (b.status == BusinessStatus.approved) const PopupMenuItem(value: 'suspend', child: Text('أوقف المطبخ')),
            ],
          ),
        ],
      ),
    );
  }
}

class _Settings extends ConsumerStatefulWidget {
  const _Settings();

  @override
  ConsumerState<_Settings> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<_Settings> {
  final _fee = TextEditingController();
  final _free = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _fee.dispose();
    _free.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value;
    final stats = ref.watch(_statsProvider).value;
    final t = Theme.of(context).textTheme;
    if (settings != null && !_loaded) {
      _loaded = true;
      _fee.text = Money.amount(settings.defaultDeliveryFeeFils);
      _free.text = settings.freeDeliveryOverFils == null ? '' : Money.amount(settings.freeDeliveryOverFils!);
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        if (stats != null)
          Row(
            children: [
              _Stat('الطلبات', '${stats.orders}'),
              const SizedBox(width: 10),
              _Stat('المبيعات المكتملة', Money.format(stats.deliveredFils)),
              const SizedBox(width: 10),
              _Stat('الزبائن', '${stats.customers}'),
            ],
          ),
        const SizedBox(height: 20),
        Text('رسوم التوصيل', style: t.titleMedium),
        const SizedBox(height: 10),
        TextField(
          controller: _fee,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'رسوم التوصيل الافتراضية', suffixText: 'د.أ'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _free,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'توصيل مجاني للطلبات فوق (اختياري)',
            suffixText: 'د.أ',
            helperText: 'اتركه فاضي إذا ما في توصيل مجاني',
          ),
        ),
        const SizedBox(height: 20),
        LoadingButton(
          label: 'احفظ الإعدادات',
          loading: _saving,
          onPressed: () async {
            final fee = Money.parse(_fee.text);
            if (fee == null) {
              showAppSnack(context, 'رسوم التوصيل مش صحيحة', error: true);
              return;
            }
            setState(() => _saving = true);
            try {
              await ref.read(adminRepositoryProvider).updateSettings(PlatformSettings(
                    defaultDeliveryFeeFils: fee,
                    freeDeliveryOverFils: _free.text.trim().isEmpty ? null : Money.parse(_free.text),
                  ));
              if (context.mounted) showAppSnack(context, 'حفظنا الإعدادات', success: true);
            } catch (e) {
              if (context.mounted) showErrorSnack(context, e);
            } finally {
              if (mounted) setState(() => _saving = false);
            }
          },
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: SoftCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              FittedBox(child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted), textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

/// Loads a private verification document through the admin repository.
class _DocThumb extends ConsumerWidget {
  const _DocThumb({required this.path});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<String>(
      future: ref.read(adminRepositoryProvider).resolveFileUrl(path),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const SizedBox(width: 90, height: 70, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
        }
        return GestureDetector(
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => Dialog(child: AppImage(snap.data!, fit: BoxFit.contain)),
          ),
          child: AppImage(snap.data!, width: 90, height: 70, radius: BorderRadius.circular(10)),
        );
      },
    );
  }
}
