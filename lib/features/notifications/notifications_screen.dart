import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../orders/order_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(myNotificationsProvider);
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          TextButton(
            onPressed: user == null
                ? null
                : () => ref.read(userDataRepositoryProvider).markAllNotificationsRead(user.id),
            child: const Text('قرأتهم كلهم'),
          ),
        ],
      ),
      body: list.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (items) => items.isEmpty
            ? const EmptyState(
                icon: Icons.notifications_off_outlined,
                title: 'ما في إشعارات',
                message: 'رح نخبرك هون بكل تحديث على طلباتك.',
              )
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.page),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final n = items[i];
                  return SoftCard(
                    color: n.read ? Colors.white : AppColors.cream,
                    padding: const EdgeInsets.all(14),
                    onTap: () {
                      ref.read(userDataRepositoryProvider).markNotificationRead(user!.id, n.id);
                      if (n.orderId != null) {
                        context.push(n.forSeller ? Routes.sellerOrder(n.orderId!) : Routes.order(n.orderId!));
                      }
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: n.forSeller ? AppColors.infoSoft : AppColors.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            n.forSeller ? Icons.storefront_rounded : Icons.receipt_long_rounded,
                            color: n.forSeller ? AppColors.info : AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(n.body, style: Theme.of(context).textTheme.bodyMedium),
                              const SizedBox(height: 4),
                              Text(AppDate.relative(n.createdAt), style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        if (!n.read)
                          Container(
                            width: 9,
                            height: 9,
                            margin: const EdgeInsets.only(top: 6),
                            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
