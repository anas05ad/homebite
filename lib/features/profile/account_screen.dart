import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/providers.dart';
import '../authentication/auth_controller.dart';
import '../orders/order_providers.dart';
import '../seller/seller_providers.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final unread = ref.watch(unreadNotificationsProvider);
    final myBusiness = ref.watch(myBusinessProvider).value;
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          if (user == null)
            SoftCard(
              color: AppColors.cream,
              child: Column(
                children: [
                  const AppLogo(size: 60),
                  const SizedBox(height: 12),
                  Text('أهلا فيك بهوم بايت', style: t.titleMedium),
                  const SizedBox(height: 4),
                  Text('سجّل دخولك عشان تطلب، تحفظ مفضلتك وتتابع طلباتك.',
                      style: t.bodyMedium?.copyWith(color: AppColors.textMuted), textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => context.push(Routes.loginFrom(Routes.account)),
                      child: const Text('تسجيل الدخول'),
                    ),
                  ),
                ],
              ),
            )
          else
            SoftCard(
              onTap: () => context.push(Routes.editProfile),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.cream,
                    child: user.photoUrl != null && user.photoUrl!.isNotEmpty
                        ? ClipOval(child: AppImage(user.photoUrl!, width: 64, height: 64))
                        : Text(user.name.isEmpty ? '؟' : user.name[0],
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.primary)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: t.titleMedium),
                        Text(Validators.localPhone(user.phone), style: t.bodySmall, textDirection: TextDirection.ltr),
                        if (user.email != null && user.email!.isNotEmpty) Text(user.email!, style: t.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.edit_outlined, color: AppColors.textMuted),
                ],
              ),
            ),
          const SizedBox(height: 18),
          _Group(children: [
            _Item(icon: Icons.receipt_long_outlined, title: 'طلباتي', onTap: () => context.go(Routes.orders)),
            _Item(icon: Icons.favorite_border_rounded, title: 'المفضلة', onTap: () => context.go(Routes.favorites)),
            if (user != null) ...[
              _Item(
                icon: Icons.location_on_outlined,
                title: 'عناويني',
                onTap: () => context.push(Routes.addresses),
              ),
              _Item(
                icon: Icons.notifications_none_rounded,
                title: 'الإشعارات',
                badge: unread,
                onTap: () => context.push(Routes.notifications),
              ),
            ],
          ]),
          const SizedBox(height: 14),
          _Group(children: [
            _Item(
              icon: Icons.storefront_outlined,
              title: myBusiness == null ? 'سجّل مطبخك البيتي' : 'لوحة البائع',
              subtitle: myBusiness == null ? 'بيع أكلك البيتي لأهل منطقتك' : myBusiness.name,
              color: AppColors.primary,
              onTap: () => context.push(user == null ? Routes.loginFrom(Routes.seller) : Routes.seller),
            ),
            if (user?.isAdmin ?? false)
              _Item(
                icon: Icons.admin_panel_settings_outlined,
                title: 'لوحة الإدارة',
                subtitle: 'مراجعة المطابخ والإعدادات',
                onTap: () => context.push(Routes.admin),
              ),
          ]),
          const SizedBox(height: 14),
          _Group(children: [
            _Item(icon: Icons.support_agent_rounded, title: 'المساعدة والدعم', onTap: () => context.push(Routes.help)),
            _Item(icon: Icons.info_outline_rounded, title: 'عن التطبيق', onTap: () => context.push(Routes.about)),
            if (user != null)
              _Item(
                icon: Icons.logout_rounded,
                title: 'تسجيل الخروج',
                color: AppColors.error,
                onTap: () async {
                  final ok = await confirmDialog(context,
                      title: 'بدك تطلع؟', message: 'رح تحتاج تسجّل دخولك كمان مرة عشان تطلب.', confirmLabel: 'اطلع');
                  if (ok) await ref.read(authControllerProvider).signOut();
                },
              ),
          ]),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SoftCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1) const Divider(indent: 56),
            ],
          ],
        ),
      );
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.title, required this.onTap, this.subtitle, this.color, this.badge = 0});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? color;
  final int badge;

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        leading: Icon(icon, color: color ?? AppColors.text),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badge > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
                child: Text('$badge', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            const Icon(Icons.chevron_left_rounded, color: AppColors.textHint),
          ],
        ),
      );
}
