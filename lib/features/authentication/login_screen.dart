import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_config.dart';
import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/providers.dart';
import 'auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.from});

  /// Where to go after signing in.
  final String? from;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  bool _sending = false;
  bool _google = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!_form.currentState!.validate()) return;
    final phone = Validators.normalizeJordanPhone(_phone.text)!;
    setState(() => _sending = true);
    try {
      final vid = await ref.read(authControllerProvider).sendOtp(phone);
      if (!mounted) return;
      if (vid == 'auto') return; // Android verified automatically; router moves on.
      final from = widget.from ?? Routes.home;
      context.push(
        '${Routes.otp}?phone=${Uri.encodeComponent(phone)}&vid=${Uri.encodeComponent(vid)}&from=${Uri.encodeComponent(from)}',
      );
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() => _google = true);
    try {
      await ref.read(authControllerProvider).signInWithGoogle();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _google = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final isMock = ref.watch(backendProvider).isMock;
    final canGoBack = context.canPop();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: canGoBack,
        actions: [
          if (!canGoBack)
            TextButton(
              onPressed: () => context.go(Routes.home),
              child: const Text('تصفّح كضيف'),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              const Center(child: AppLogo(size: 76)),
              const SizedBox(height: 24),
              Text('يا هلا فيك! 👋', style: t.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                'سجّل دخولك برقم موبايلك عشان تطلب وتتابع طلباتك.',
                style: t.bodyLarge?.copyWith(color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              Text('رقم الموبايل', style: t.titleSmall),
              const SizedBox(height: 8),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+٠-٩ ]')),
                    LengthLimitingTextInputFormatter(14),
                  ],
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 1),
                  decoration: InputDecoration(
                    hintText: '07X XXX XXXX',
                    prefixIcon: Container(
                      width: 92,
                      alignment: Alignment.center,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: const BoxDecoration(
                        border: BorderDirectional(end: BorderSide(color: AppColors.border)),
                      ),
                      child: const Text('🇯🇴  +962', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  validator: Validators.phone,
                  onFieldSubmitted: (_) => _sendCode(),
                ),
              ),
              const SizedBox(height: 22),
              LoadingButton(label: 'ابعتلي رمز التحقق', loading: _sending, onPressed: _sendCode),
              const SizedBox(height: 22),
              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('أو', style: TextStyle(color: AppColors.textMuted)),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 22),
              OutlinedButton(
                onPressed: _google ? null : _googleSignIn,
                child: _google
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('G', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.info)),
                          SizedBox(width: 10),
                          Flexible(child: Text('كمّل باستخدام Google', overflow: TextOverflow.ellipsis)),
                        ],
                      ),
              ),
              const SizedBox(height: 26),
              Text(
                'لما تكمّل، إنت موافق على شروط الاستخدام وسياسة الخصوصية.',
                style: t.bodySmall,
                textAlign: TextAlign.center,
              ),
              if (isMock) ...[
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.infoSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'وضع تجريبي: رمز التحقق دايماً ${AppConfig.mockOtpCode}\n'
                    'حساب بائع تجريبي: ${AppConfig.demoSellerPhone}\n'
                    'حساب إدارة تجريبي: ${AppConfig.demoAdminPhone}',
                    style: TextStyle(color: AppColors.info, height: 1.7, fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
