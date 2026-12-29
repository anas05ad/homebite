import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  static const primary = Color(0xFFE87532);
  static const primaryDark = Color(0xFFC85A1E);
  static const primarySoft = Color(0xFFFDE3D2);
  static const cream = Color(0xFFFFF7ED);
  static const background = Color(0xFFFAFAF8);
  static const surface = Colors.white;
  static const text = Color(0xFF252525);
  static const textMuted = Color(0xFF6E6A66);
  static const textHint = Color(0xFFA39E98);
  static const border = Color(0xFFEFE9E1);
  static const success = Color(0xFF3FA66B);
  static const successSoft = Color(0xFFE3F4EA);
  static const warning = Color(0xFFF0A72E);
  static const warningSoft = Color(0xFFFFF1D9);
  static const error = Color(0xFFD64545);
  static const errorSoft = Color(0xFFFBE4E4);
  static const star = Color(0xFFF5B301);
  static const info = Color(0xFF3B7DD8);
  static const infoSoft = Color(0xFFE3EEFB);

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: const Color(0xFF7A4A21).withValues(alpha: 0.07),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];
}
