import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/providers.dart';
import '../profile/profile_photo_picker.dart';
import 'auth_controller.dart';

class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key, this.from});
  final String? from;

  @override
  ConsumerState<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  String? _photo;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final u = ref.read(currentUserProvider);
    _email.text = u?.email ?? '';
    _photo = u?.photoUrl;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _saving = true);
    try {
      final phone = user.phone.isEmpty ? Validators.normalizeJordanPhone(_phone.text)! : user.phone;
      await ref.read(authControllerProvider).saveProfile(user.copyWith(
            name: _name.text.trim(),
            email: _email.text.trim().isEmpty ? null : _email.text.trim(),
            photoUrl: _photo,
            phone: phone,
          ));
      // The router continues to the original destination.
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    final needsPhone = user != null && user.phone.isEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Text('خلّينا نتعرف عليك'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () => ref.read(authControllerProvider).signOut(),
            child: const Text('خروج', style: TextStyle(color: AppColors.textMuted)),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              ProfilePhotoPicker(
                url: _photo,
                name: _name.text,
                onChanged: (url) => setState(() => _photo = url),
              ),
              const SizedBox(height: 8),
              Center(child: Text('صورة شخصية (اختياري)', style: t.bodySmall)),
              const SizedBox(height: 26),
              Text('الاسم الكامل', style: t.titleSmall),
              const SizedBox(height: 8),
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(hintText: 'مثلاً: محمد الخطيب'),
                validator: Validators.name,
                onChanged: (_) => setState(() {}),
              ),
              if (needsPhone) ...[
                const SizedBox(height: 18),
                Text('رقم الموبايل', style: t.titleSmall),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(hintText: '07X XXX XXXX'),
                  validator: Validators.phone,
                ),
              ],
              const SizedBox(height: 18),
              Text('الإيميل (اختياري)', style: t.titleSmall),
              const SizedBox(height: 8),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'name@example.com'),
                validator: Validators.optionalEmail,
              ),
              const SizedBox(height: 30),
              LoadingButton(label: 'يلا كمّل', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
