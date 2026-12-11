import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Text styles. The platform font (Roboto on Android) is used with custom
/// weights, sizes and spacing. Urdu text falls back to the system Naskh font.
abstract final class AppTypography {
  static const TextTheme textTheme = TextTheme(
    displaySmall: TextStyle(
      fontSize: 34, fontWeight: FontWeight.w800, height: 1.15,
      letterSpacing: -0.5, color: AppColors.textPrimary,
    ),
    headlineMedium: TextStyle(
      fontSize: 26, fontWeight: FontWeight.w800, height: 1.2,
      letterSpacing: -0.3, color: AppColors.textPrimary,
    ),
    headlineSmall: TextStyle(
      fontSize: 22, fontWeight: FontWeight.w700, height: 1.25,
      color: AppColors.textPrimary,
    ),
    titleLarge: TextStyle(
      fontSize: 19, fontWeight: FontWeight.w700, height: 1.3,
      color: AppColors.textPrimary,
    ),
    titleMedium: TextStyle(
      fontSize: 16, fontWeight: FontWeight.w600, height: 1.35,
      color: AppColors.textPrimary,
    ),
    titleSmall: TextStyle(
      fontSize: 14, fontWeight: FontWeight.w600, height: 1.35,
      color: AppColors.textPrimary,
    ),
    bodyLarge: TextStyle(
      fontSize: 16, fontWeight: FontWeight.w400, height: 1.5,
      color: AppColors.textSecondary,
    ),
    bodyMedium: TextStyle(
      fontSize: 14, fontWeight: FontWeight.w400, height: 1.5,
      color: AppColors.textSecondary,
    ),
    bodySmall: TextStyle(
      fontSize: 12, fontWeight: FontWeight.w400, height: 1.45,
      color: AppColors.textMuted,
    ),
    labelLarge: TextStyle(
      fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0.2,
    ),
    labelMedium: TextStyle(
      fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.2,
    ),
    labelSmall: TextStyle(
      fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6,
    ),
  );

  /// Style for Urdu lines: slightly larger with taller line height for Naskh script.
  static TextStyle urdu(TextStyle? base) => (base ?? const TextStyle()).copyWith(
        fontSize: ((base?.fontSize ?? 14) + 2),
        height: 1.8,
        letterSpacing: 0,
      );

  /// [textTheme] adjusted for Urdu: Naskh script needs more line height and no
  /// letter spacing (spacing breaks the joins between letters).
  static TextTheme urduTextTheme() {
    TextStyle? fit(TextStyle? s) =>
        s?.copyWith(fontSize: (s.fontSize ?? 14) + 1, height: 1.75, letterSpacing: 0);
    const t = textTheme;
    return TextTheme(
      displaySmall: fit(t.displaySmall),
      headlineMedium: fit(t.headlineMedium),
      headlineSmall: fit(t.headlineSmall),
      titleLarge: fit(t.titleLarge),
      titleMedium: fit(t.titleMedium),
      titleSmall: fit(t.titleSmall),
      bodyLarge: fit(t.bodyLarge),
      bodyMedium: fit(t.bodyMedium),
      bodySmall: fit(t.bodySmall),
      labelLarge: fit(t.labelLarge),
      labelMedium: fit(t.labelMedium),
      labelSmall: fit(t.labelSmall),
    );
  }
}
