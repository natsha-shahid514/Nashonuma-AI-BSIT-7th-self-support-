import 'package:material_ui/material_ui.dart';

/// Spacing scale (4-point grid). Use these instead of ad-hoc numbers.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Default horizontal padding for screens.
  static const EdgeInsets screen = EdgeInsets.symmetric(horizontal: xl);
}

/// Corner radii.
abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

/// Soft elevation used by cards and floating elements.
abstract final class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x140F2A43), blurRadius: 18, offset: Offset(0, 6)),
  ];
  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x260B5CAD), blurRadius: 24, offset: Offset(0, 10)),
  ];
}
