import 'package:material_ui/material_ui.dart';

import '../data/child_repository.dart';
import '../data/measurement_repository.dart';
import '../services/preferences_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';
import 'app_scope.dart';
import 'routes.dart';

/// Root widget: theme, routes and app-wide services.
class NashonumaApp extends StatelessWidget {
  const NashonumaApp({
    super.key,
    required this.preferences,
    required this.children,
    required this.measurements,
  });

  final PreferencesService preferences;
  final ChildRepository children;
  final MeasurementRepository measurements;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      preferences: preferences,
      children: children,
      measurements: measurements,
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
