import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../cart/cart_controller.dart';

/// Thin layer between the auth screens and [AuthRepository].
class AuthController {
  AuthController(this.ref);
  final Ref ref;

  Future<String> sendOtp(String phoneE164) => ref.read(authRepositoryProvider).sendOtp(phoneE164);

  Future<AppUser> verifyOtp(String verificationId, String code, String phoneE164) => ref
      .read(authRepositoryProvider)
      .verifyOtp(verificationId: verificationId, code: code, phoneE164: phoneE164);

  Future<AppUser> signInWithGoogle() => ref.read(authRepositoryProvider).signInWithGoogle();

  Future<AppUser> saveProfile(AppUser user) => ref.read(authRepositoryProvider).updateProfile(user);

  Future<void> signOut() async {
    ref.read(cartProvider.notifier).removePromotion();
    await ref.read(authRepositoryProvider).signOut();
  }
}

final authControllerProvider = Provider((ref) => AuthController(ref));
