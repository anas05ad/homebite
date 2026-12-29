import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../home/delivery_location_controller.dart';

final myAddressesProvider = StreamProvider<List<Address>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(userDataRepositoryProvider).watchAddresses(user.id);
});

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(myAddressesProvider);
    final current = ref.watch(deliveryLocationProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('عناويني')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.editAddress()),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('عنوان جديد', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: addresses.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.location_off_outlined,
                title: 'ما عندك عناوين محفوظة',
                message: 'ضيف عنوان البيت أو الشغل عشان تطلب أسرع.',
                actionLabel: 'ضيف عنوان',
                onAction: () => context.push(Routes.editAddress()),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.page, AppSpacing.page, 100),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final a = list[i];
                  final selected = current.addressId == a.id;
                  return SoftCard(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: ListTile(
                      onTap: () {
                        ref.read(deliveryLocationProvider.notifier).set(DeliveryLocation.fromAddress(a));
                        showAppSnack(context, 'صار التوصيل على «${a.label}»', success: true);
                      },
                      leading: Icon(
                        a.label == 'الشغل' ? Icons.work_outline_rounded : Icons.home_outlined,
                        color: AppColors.primary,
                      ),
                      title: Row(
                        children: [
                          Text(a.label, style: const TextStyle(fontWeight: FontWeight.w800)),
                          if (selected) ...[
                            const SizedBox(width: 8),
                            const InfoPill(
                              icon: Icons.check_rounded,
                              label: 'المختار',
                              color: AppColors.success,
                              background: AppColors.successSoft,
                            ),
                          ],
                        ],
                      ),
                      subtitle: Text(a.summary),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') {
                            context.push(Routes.editAddress(a.id));
                          } else {
                            final ok = await confirmDialog(context,
                                title: 'تحذف العنوان؟', message: a.summary, destructive: true, confirmLabel: 'احذف');
                            if (ok) {
                              final user = ref.read(currentUserProvider)!;
                              await ref.read(userDataRepositoryProvider).deleteAddress(user.id, a.id);
                            }
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('تعديل')),
                          PopupMenuItem(value: 'delete', child: Text('حذف')),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
