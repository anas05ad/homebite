import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/jordan_areas.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/providers.dart';
import '../../profile/addresses_screen.dart';
import '../delivery_location_controller.dart';

/// Lets the customer pick a saved address, an area, or use GPS.
/// Returns the chosen area name, or null if dismissed.
Future<String?> showAreaPicker(BuildContext context, WidgetRef ref, {bool showGps = true}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _AreaPicker(showGps: showGps),
  );
}

class _AreaPicker extends ConsumerStatefulWidget {
  const _AreaPicker({required this.showGps});
  final bool showGps;

  @override
  ConsumerState<_AreaPicker> createState() => _AreaPickerState();
}

class _AreaPickerState extends ConsumerState<_AreaPicker> {
  bool _locating = false;

  Future<void> _gps() async {
    setState(() => _locating = true);
    try {
      final area = await ref.read(deliveryLocationProvider.notifier).useCurrentPosition();
      if (mounted) Navigator.pop(context, area.name);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(deliveryLocationProvider);
    final addresses = ref.watch(myAddressesProvider).value ?? const [];
    final user = ref.watch(currentUserProvider);
    final t = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text('التوصيل لوين؟', style: t.titleLarge),
          const SizedBox(height: 14),
          if (widget.showGps)
            _Tile(
              icon: Icons.my_location_rounded,
              title: 'استخدم موقعي الحالي',
              trailing: _locating
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : null,
              onTap: _locating ? null : _gps,
            ),
          if (addresses.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('عناويني', style: t.titleSmall?.copyWith(color: AppColors.textMuted)),
            const SizedBox(height: 6),
            for (final a in addresses)
              _Tile(
                icon: a.label == 'الشغل' ? Icons.work_outline_rounded : Icons.home_outlined,
                title: a.label,
                subtitle: a.summary,
                selected: current.addressId == a.id,
                onTap: () {
                  ref.read(deliveryLocationProvider.notifier).set(DeliveryLocation.fromAddress(a));
                  Navigator.pop(context, a.area);
                },
              ),
          ],
          if (user != null)
            _Tile(
              icon: Icons.add_location_alt_outlined,
              title: 'ضيف عنوان جديد',
              onTap: () {
                Navigator.pop(context);
                context.push(Routes.editAddress());
              },
            ),
          const SizedBox(height: 10),
          Text('أو اختار منطقتك', style: t.titleSmall?.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in JordanAreas.all)
                ChoiceChip(
                  label: Text(a.name),
                  selected: current.addressId == null && current.area == a.name,
                  onSelected: (_) {
                    ref.read(deliveryLocationProvider.notifier).setArea(a);
                    Navigator.pop(context, a.name);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.selected = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.primarySoft : AppColors.cream,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Icon(icon, color: AppColors.primary),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: trailing ?? (selected ? const Icon(Icons.check_circle_rounded, color: AppColors.primary) : null),
          onTap: onTap,
        ),
      ),
    );
  }
}
