import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import 'auth_controller.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.phone, required this.verificationId, this.from});

  final String phone;
  final String verificationId;
  final String? from;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const _length = 6;
  final _code = TextEditingController();
  final _focus = FocusNode();
  late String _verificationId = widget.verificationId;
  bool _verifying = false;
  int _seconds = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_seconds == 0) {
        t.cancel();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  Future<void> _verify() async {
    if (_code.text.length != _length || _verifying) return;
    setState(() => _verifying = true);
    try {
      await ref.read(authControllerProvider).verifyOtp(_verificationId, _code.text, widget.phone);
      // The router redirects automatically once the session changes.
    } catch (e) {
      if (!mounted) return;
      showErrorSnack(context, e);
      _code.clear();
      setState(() {});
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    try {
      _verificationId = await ref.read(authControllerProvider).sendOtp(widget.phone);
      if (!mounted) return;
      showAppSnack(context, 'بعتنالك رمز جديد', success: true);
      _startTimer();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final code = _code.text;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Container(
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.cream, shape: BoxShape.circle),
              child: const Icon(Icons.sms_outlined, size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 22),
            Text('اكتب رمز التحقق', style: t.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                text: 'بعتنا رمز من 6 أرقام على ',
                children: [
                  TextSpan(
                    text: Validators.localPhone(widget.phone),
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.text),
                  ),
                ],
              ),
              style: t.bodyLarge?.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            // One hidden text field drives six visual boxes.
            GestureDetector(
              onTap: () => _focus.requestFocus(),
              child: Stack(
                children: [
                  Opacity(
                    opacity: 0,
                    child: TextField(
                      controller: _code,
                      focusNode: _focus,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(_length),
                      ],
                      onChanged: (v) {
                        setState(() {});
                        if (v.length == _length) _verify();
                      },
                    ),
                  ),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < _length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 48,
                            height: 58,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: i == code.length && _focus.hasFocus ? AppColors.primary : AppColors.border,
                                width: i == code.length ? 2 : 1.4,
                              ),
                            ),
                            child: Text(
                              i < code.length ? code[i] : '',
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            LoadingButton(
              label: 'تأكيد',
              loading: _verifying,
              onPressed: code.length == _length ? _verify : null,
            ),
            const SizedBox(height: 18),
            Center(
              child: _seconds > 0
                  ? Text('بتقدر تطلب رمز جديد بعد $_seconds ثانية', style: t.bodyMedium?.copyWith(color: AppColors.textMuted))
                  : TextButton(onPressed: _resend, child: const Text('ما وصلني الرمز، ابعتوه كمان مرة')),
            ),
          ],
        ),
      ),
    );
  }
}
