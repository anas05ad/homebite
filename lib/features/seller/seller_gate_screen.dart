import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_assets.dart';
import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import 'seller_dashboard_screen.dart';
import 'seller_providers.dart';

/// Decides what a seller sees: registration, review status or dashboard.
class SellerGateScreen extends ConsumerWidget {
  const SellerGateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(myBusinessProvider);
    return business.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (e, _) => Scaffold(appBar: AppBar(), body: ErrorView(error: e)),
      data: (b) {
        if (b == null) return const _Intro();
        return switch (b.status) {
          BusinessStatus.approved => const SellerDashboardScreen(),
          _ => _Status(business: b),
        };
      },
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget point(IconData icon, String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: AppColors.primaryDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleSmall),
                    Text(body, style: t.bodyMedium?.copyWith(color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('سجّل مطبخك')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppImage(AppAssets.food('pastries'), height: 180, radius: BorderRadius.circular(24)),
          const SizedBox(height: 20),
          Text('حوّل طبخك لمشروع! 👩‍🍳', style: t.headlineSmall),
          const SizedBox(height: 8),
          Text('سجّل مطبخك البيتي على هوم بايت ووصّل أكلك لزبائن جداد بمنطقتك.',
              style: t.bodyLarge?.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 22),
          point(Icons.storefront_rounded, 'صفحة خاصة لمطبخك', 'منيو بصورك وأسعارك، وتقييمات الزبائن.'),
          point(Icons.notifications_active_outlined, 'طلبات مباشرة على موبايلك', 'بتوصلك الطلبات وبتقبلها بكبسة.'),
          point(Icons.insights_rounded, 'أرقامك واضحة', 'مبيعاتك اليومية والشهرية وأكثر أكلاتك مبيعاً.'),
          point(Icons.pause_circle_outline_rounded, 'إنتِ بتتحكمي', 'وقّفي استقبال الطلبات وقت ما بدك.'),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () => context.push(Routes.sellerRegister),
            child: const Text('يلا نسجّل المطبخ'),
          ),
        ],
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.business});
  final Business business;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final (icon, color, title, body) = switch (business.status) {
      BusinessStatus.pending => (
          Icons.hourglass_top_rounded,
          AppColors.warning,
          'طلبك قيد المراجعة',
          'استلمنا معلومات «${business.name}». فريقنا بيراجع الوثائق عادةً خلال يومين عمل، ورح نبعتلك إشعار أول ما يتفعّل المطبخ.',
        ),
      BusinessStatus.rejected => (
          Icons.edit_note_rounded,
          AppColors.error,
          'طلبك بحاجة تعديل',
          'السبب: ${business.rejectionReason ?? 'غير محدد'}\nعدّل المعلومات وابعت الطلب كمان مرة.',
        ),
      _ => (
          Icons.block_rounded,
          AppColors.error,
          'المطبخ موقوف',
          'تم إيقاف المطبخ مؤقتاً من الإدارة. تواصل مع الدعم لمعرفة التفاصيل.',
        ),
    };
    return Scaffold(
      appBar: AppBar(title: Text(business.name)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, size: 60, color: color),
            ),
            const SizedBox(height: 22),
            Text(title, style: t.headlineSmall),
            const SizedBox(height: 10),
            Text(body, textAlign: TextAlign.center, style: t.bodyLarge?.copyWith(color: AppColors.textMuted)),
            const Spacer(),
            if (business.status != BusinessStatus.suspended)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => context.push(Routes.sellerRegister),
                  child: const Text('عدّل معلومات المطبخ'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
