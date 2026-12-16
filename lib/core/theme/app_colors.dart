import 'package:flutter/material.dart';

/// كل ألوان التطبيق هنا. ممنوع كتابة لون يدوي داخل الشاشات.
/// استخدم `AppColors.of(context)` للألوان المتوافقة مع Light/Dark Mode.
/// الثوابت الاستاتيكية محفوظة للتوافق مع الكود القديم والاختبارات.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF17453C); // زيتي غامق
  static const Color secondary = Color(0xFF527C66); // أخضر فاتح
  static const Color accent = Color(0xFF527C66); // (نفس secondary، محفوظ للتوافق)
  static const Color background = Color(0xFFF3EFE8); // كريمي
  static const Color surface = Color(0xFFFFFFFF);
  static const Color chip = Color(0xFFE4EBE5); // خلفية خفيفة مائلة للأخضر
  static const Color border = Color(0xFFE2DCCF);
  static const Color textPrimary = Color(0xFF12211D);
  static const Color textSecondary = Color(0xFF7B8780);
  static const Color onPrimary = Color(0xFFF3EFE8);
  static const Color success = Color(0xFF2E7D4F);
  static const Color error = Color(0xFFC8553D);

  /// يرجّع باليت الألوان الحالية حسب الثيم (Light أو Dark).
  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? AppPalette.light;
}

/// باليت ألوان متكيفة مع Light و Dark Mode عبر [ThemeExtension].
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.primary,
    required this.primaryText,
    required this.secondary,
    required this.accent,
    required this.background,
    required this.surface,
    required this.chip,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.onPrimary,
    required this.success,
    required this.error,
  });

  final Color primary;
  final Color primaryText;
  final Color secondary;
  final Color accent;
  final Color background;
  final Color surface;
  final Color chip;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color onPrimary;
  final Color success;
  final Color error;

  static const light = AppPalette(
    primary: AppColors.primary,
    primaryText: AppColors.primary,
    secondary: AppColors.secondary,
    accent: AppColors.accent,
    background: AppColors.background,
    surface: AppColors.surface,
    chip: AppColors.chip,
    border: AppColors.border,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    onPrimary: AppColors.onPrimary,
    success: AppColors.success,
    error: AppColors.error,
  );

  static const dark = AppPalette(
    primary: Color(0xFF2A6B56),
    primaryText: Color(0xFF7CC0A0),
    secondary: Color(0xFF78AE93),
    accent: Color(0xFF78AE93),
    background: Color(0xFF0E1614),
    surface: Color(0xFF182320),
    chip: Color(0xFF21322D),
    border: Color(0xFF2D403A),
    textPrimary: Color(0xFFEFF2F0),
    textSecondary: Color(0xFF9AA8A0),
    onPrimary: Color(0xFFF3EFE8),
    success: Color(0xFF56C28A),
    error: Color(0xFFE5735C),
  );

  @override
  AppPalette copyWith({
    Color? primary,
    Color? primaryText,
    Color? secondary,
    Color? accent,
    Color? background,
    Color? surface,
    Color? chip,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? onPrimary,
    Color? success,
    Color? error,
  }) {
    return AppPalette(
      primary: primary ?? this.primary,
      primaryText: primaryText ?? this.primaryText,
      secondary: secondary ?? this.secondary,
      accent: accent ?? this.accent,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      chip: chip ?? this.chip,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      onPrimary: onPrimary ?? this.onPrimary,
      success: success ?? this.success,
      error: error ?? this.error,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      chip: Color.lerp(chip, other.chip, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
    );
  }
}
