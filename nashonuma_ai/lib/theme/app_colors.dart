import 'package:material_ui/material_ui.dart';

/// Brand palette for Nashonuma-AI: healthcare blue, teal and white.
///
/// Every colour in the app comes from here, so the palette can be tuned in one place.
abstract final class AppColors {
  // Brand
  static const primary = Color(0xFF0B5CAD);
  static const primaryDark = Color(0xFF083F7A);
  static const primaryLight = Color(0xFFE3EEFA);
  static const secondary = Color(0xFF0E9F9A);
  static const secondaryDark = Color(0xFF075E5B);
  static const secondaryLight = Color(0xFFDFF4F2);

  // Surfaces
  static const background = Color(0xFFF4F8FB);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFEDF3F8);
  static const border = Color(0xFFD9E3EC);
  static const borderLight = Color(0xFFE8EEF4);

  // Text
  static const textPrimary = Color(0xFF0F2A43);
  static const textSecondary = Color(0xFF5A6E82);
  static const textMuted = Color(0xFF8A9BAC);
  static const textOnDark = Color(0xFFFFFFFF);

  // Semantic tones (used later for screening categories and alerts)
  static const success = Color(0xFF1E9E66);
  static const successLight = Color(0xFFE2F5EC);
  static const warning = Color(0xFFD98A12);
  static const warningLight = Color(0xFFFCF0DC);
  static const danger = Color(0xFFD64545);
  static const dangerLight = Color(0xFFFBE5E5);
  static const info = Color(0xFF2B7BD6);
  static const infoLight = Color(0xFFE2EEFB);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, secondary],
  );

  static const splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primaryDark, primary, secondary],
    stops: [0.0, 0.55, 1.0],
  );
}
