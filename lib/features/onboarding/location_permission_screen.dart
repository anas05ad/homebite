import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/feedback.dart';
import '../home/delivery_location_controller.dart';
import '../home/widgets/area_picker_sheet.dart';
import 'onboarding_controller.dart';

class LocationPermissionScreen extends ConsumerStatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  ConsumerState<LocationPermissionScreen> createState() => _LocationPermissionScreenState();
}

class _LocationPermissionScreenState extends ConsumerState<LocationPermissionScreen> {
  bool _loading = false;

  Future<void> _finish() async {
    await ref.read(onboardingDoneProvider.notifier).complete();
    if (mounted) context.go(Routes.loginFrom(Routes.home));
  }

  Future<void> _useGps() async {
    setState(() => _loading = true);
    try {
      final area = await ref.read(deliveryLocationProvider.notifier).useCurrentPosition();
      if (!mounted) return;
      showAppSnack(context, 'تمام! رح نوريك المطابخ القريبة من ${area.name}', success: true);
      await _finish();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickManually() async {
    final area = await showAreaPicker(context, ref, showGps: false);
    if (area != null) await _finish();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 170,
                height: 170,
                decoration: const BoxDecoration(color: AppColors.cream, shape: BoxShape.circle),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 118,
                      height: 118,
                      decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                    ),
                    const Icon(Icons.location_on_rounded, size: 72, color: AppColors.primary),
                  ],
                ),
              ),
              const SizedBox(height: 34),
              Text('وين بدك نوصّلك الأكل؟', style: t.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                'بنستخدم موقعك عشان نوريك المطابخ البيتية اللي بتوصّل لمنطقتك ونحسب وقت التوصيل. ما بنشارك موقعك مع حدا.',
                textAlign: TextAlign.center,
                style: t.bodyLarge?.copyWith(color: AppColors.textMuted),
              ),
              const Spacer(flex: 2),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _loading ? null : _useGps,
                  icon: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.my_location_rounded),
                  label: const Text('استخدم موقعي الحالي'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : _pickManually,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('باختار المنطقة بنفسي'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
