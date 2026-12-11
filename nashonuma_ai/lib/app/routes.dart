import 'package:material_ui/material_ui.dart';

import '../models/child.dart';
import '../screens/children/child_detail_screen.dart';
import '../screens/children/child_form_screen.dart';
import '../screens/growth/growth_charts_screen.dart';
import '../screens/measurements/measurement_detail_screen.dart';
import '../screens/measurements/measurement_form_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/settings/reminders_screen.dart';
import '../screens/shell/main_shell.dart';
import '../screens/splash/splash_screen.dart';

/// Named routes for the whole app.
abstract final class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const home = '/home';

  /// Argument: the [Child] to edit, or null to register a new child.
  static const childForm = '/children/form';

  /// Argument: the child's database id (int).
  static const childDetail = '/children/detail';

  /// Argument: [MeasurementFormArgs].
  static const measurementForm = '/measurements/form';

  /// Argument: [MeasurementDetailArgs].
  static const measurementDetail = '/measurements/detail';

  /// Argument: the child's database id (int).
  static const growthCharts = '/children/growth';

  static const reminders = '/settings/reminders';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final Widget page = switch (settings.name) {
      splash => const SplashScreen(),
      onboarding => const OnboardingScreen(),
      home => const MainShell(),
      childForm => ChildFormScreen(existing: settings.arguments as Child?),
      childDetail => ChildDetailScreen(childId: settings.arguments! as int),
      measurementForm => MeasurementFormScreen(args: settings.arguments! as MeasurementFormArgs),
      measurementDetail => MeasurementDetailScreen(args: settings.arguments! as MeasurementDetailArgs),
      growthCharts => GrowthChartsScreen(childId: settings.arguments! as int),
      reminders => const RemindersScreen(),
      _ => const MainShell(),
    };
    return _FadeSlideRoute(page: page, settings: settings);
  }
}

/// Soft fade + slight upward slide between screens.
class _FadeSlideRoute extends PageRouteBuilder<dynamic> {
  _FadeSlideRoute({required Widget page, super.settings})
      : super(
          transitionDuration: const Duration(milliseconds: 450),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (_, _, _) => page,
          transitionsBuilder: (_, animation, _, child) {
            final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
                child: child,
              ),
            );
          },
        );
}
