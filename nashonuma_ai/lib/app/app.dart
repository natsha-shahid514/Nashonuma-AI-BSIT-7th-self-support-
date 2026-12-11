import 'package:material_ui/material_ui.dart';

import '../core/ml/screening_service.dart';
import '../core/who/who_calculator.dart';
import '../data/child_repository.dart';
import '../data/measurement_repository.dart';
import '../services/app_lock_service.dart';
import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';
import 'app_lock_gate.dart';
import 'app_scope.dart';
import 'routes.dart';

/// Root widget: theme, routes, app-wide services and the PIN lock.
class NashonumaApp extends StatefulWidget {
  const NashonumaApp({
    super.key,
    required this.preferences,
    required this.children,
    required this.measurements,
    required this.lock,
    required this.who,
    required this.screening,
  });

  final PreferencesService preferences;
  final ChildRepository children;
  final MeasurementRepository measurements;
  final AppLockService lock;
  final WhoCalculator who;
  final ScreeningService screening;

  @override
  State<NashonumaApp> createState() => _NashonumaAppState();
}

class _NashonumaAppState extends State<NashonumaApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return AppScope(
      preferences: widget.preferences,
      children: widget.children,
      measurements: widget.measurements,
      lock: widget.lock,
      who: widget.who,
      screening: widget.screening,
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        navigatorKey: _navigatorKey,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        builder: (context, child) =>
            AppLockGate(lock: widget.lock, navigatorKey: _navigatorKey, child: child!),
      ),
    );
  }
}
