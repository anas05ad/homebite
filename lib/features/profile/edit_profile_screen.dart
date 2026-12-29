import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/providers.dart';
import '../authentication/auth_controller.dart';
import 'profile_photo_picker.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: ref.read(currentUserProvider)?.name);
  late final _email = TextEditingController(text: ref.read(currentUserProvider)?.email);
  late String? _photo = ref.read(currentUserProvider)?.photoUrl;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(authControllerProvider).saveProfile(user.copyWith(
            name: _name.text.trim(),
            email: _email.text.trim(),
            photoUrl: _photo,
          ));
      if (!mounted) return;
      showAppSnack(context, 'حفظنا معلوماتك', success: true);
      context.pop();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('معلوماتي')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.page + 4),
          children: [
            ProfilePhotoPicker(url: _photo, name: _name.text, onChanged: (u) => setState(() => _photo = u)),
            const SizedBox(height: 26),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'الاسم الكامل'),
              validator: Validators.name,
            ),
            const SizedBox(height: 14),
            TextFormField(
              initialValue: user == null ? '' : Validators.localPhone(user.phone),
              enabled: false,
              decoration: const InputDecoration(
                labelText: 'رقم الموبايل',
                helperText: 'رقم الموبايل مربوط بحسابك وما بتقدر تغيّره من هون',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'الإيميل (اختياري)'),
              validator: Validators.optionalEmail,
            ),
            const SizedBox(height: 28),
            LoadingButton(label: 'احفظ', loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
