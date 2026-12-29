import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/providers.dart';
import '../cart/cart_controller.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _faq = [
    ('كيف بطلب؟', 'اختار المطبخ، ضيف الأكل للسلة، اختار عنوانك وطريقة الدفع وأكّد الطلب. بتقدر تتابع حالته لحظة بلحظة من «طلباتي».'),
    ('ليش ما بقدر أطلب من مطبخين بنفس الطلب؟', 'كل مطبخ بيحضّر وبوصّل طلبه لحاله، فبنخلي كل طلب من مطبخ واحد عشان يوصلك سخن وبوقته.'),
    ('بقدر ألغي الطلب؟', 'آه، قبل ما يوافق عليه المطبخ. بعد هيك تواصل مع المطبخ مباشرة من صفحة الطلب.'),
    ('كيف بدفع؟', 'حالياً الدفع كاش عند الاستلام. الدفع الإلكتروني جاي قريباً إن شاء الله.'),
    ('كيف بسجّل مطبخي البيتي؟', 'من «حسابي» اختار «سجّل مطبخك البيتي»، عبّي المعلومات وارفع الوثائق، وفريقنا بيراجع الطلب خلال يومين.'),
    ('الأكل نظيف ومضمون؟', 'كل مطبخ بنراجع وثائقه وشهادته الصحية قبل ما يظهر بالتطبيق، وتقييمات الزبائن بتساعدنا نحافظ على الجودة.'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('المساعدة والدعم')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Text('أسئلة بتتكرر', style: t.titleMedium),
          const SizedBox(height: 10),
          SoftCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final q in _faq)
                  ExpansionTile(
                    shape: const Border(),
                    title: Text(q.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [Text(q.$2, style: t.bodyMedium?.copyWith(color: AppColors.textMuted))],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('تواصل معنا', style: t.titleMedium),
          const SizedBox(height: 10),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.chat_outlined, color: AppColors.success),
                  title: const Text('واتساب', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('بنرد عليك من 9 الصبح لـ 11 بالليل'),
                  onTap: () => _open(context, Uri.parse('https://wa.me/${AppConfig.supportWhatsapp}')),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.phone_outlined, color: AppColors.primary),
                  title: const Text('اتصل فينا', style: TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () => _open(context, Uri(scheme: 'tel', path: AppConfig.supportPhone)),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.email_outlined, color: AppColors.info),
                  title: const Text('إيميل', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text(AppConfig.supportEmail),
                  onTap: () => _open(context, Uri(scheme: 'mailto', path: AppConfig.supportEmail)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) showAppSnack(context, 'ما قدرنا نفتح الرابط', error: true);
  }
}

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final backend = ref.watch(backendProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('عن التطبيق')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Center(child: AppLogo(size: 92)),
          const SizedBox(height: 16),
          Text(AppConfig.appName, style: t.headlineSmall, textAlign: TextAlign.center),
          Text('الإصدار 1.0.0', style: t.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          Text(
            '${AppConfig.tagline}\n\nهوم بايت منصة أردنية بتوصلك بالمطابخ البيتية والمشاريع العائلية الصغيرة بمنطقتك. هدفنا ندعم الستات والعيلات اللي بتطبخ من بيتها، ونوصل لكل بيت أكل طيب ونظيف بسعر معقول.',
            style: t.bodyLarge?.copyWith(height: 1.7),
            textAlign: TextAlign.center,
          ),
          if (backend.isMock) ...[
            const SizedBox(height: 30),
            const Divider(),
            const SizedBox(height: 12),
            Text('وضع تجريبي', style: t.titleSmall, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text('التطبيق شغّال ببيانات تجريبية محفوظة على الجهاز.', style: t.bodySmall, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('رجّع البيانات التجريبية من الأول'),
              onPressed: () async {
                final ok = await confirmDialog(context,
                    title: 'إعادة ضبط البيانات؟',
                    message: 'رح نمسح الطلبات والعناوين والتعديلات اللي عملتها ونرجّع البيانات الأصلية.',
                    destructive: true);
                if (!ok) return;
                await backend.mockDatabase?.reset();
                ref.read(cartProvider.notifier).clear();
                if (context.mounted) showAppSnack(context, 'رجعت البيانات التجريبية', success: true);
              },
            ),
          ],
        ],
      ),
    );
  }
}
