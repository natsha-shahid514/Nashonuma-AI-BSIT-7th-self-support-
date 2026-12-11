import 'package:material_ui/material_ui.dart';

import '../core/ml/screening_service.dart';
import '../core/who/who_calculator.dart';
import '../data/child_repository.dart';
import '../data/measurement_repository.dart';
import '../l10n/app_language.dart';
import '../services/app_lock_service.dart';
import '../services/preferences_service.dart';
import '../services/reminder_service.dart';
import '../services/report_exporter.dart';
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
    required this.reminders,
    this.exporter = const SystemReportExporter(),
  });

  final PreferencesService preferences;
  final ChildRepository children;
  final MeasurementRepository measurements;
  final AppLockService lock;
  final WhoCalculator who;
  final ScreeningService screening;
  final ReminderService reminders;

  /// Shares or prints finished reports. Tests pass a fake.
  final ReportExporter exporter;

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
      reminders: widget.reminders,
      exporter: widget.exporter,
      // Rebuilds the whole app when the language changes.
      child: ListenableBuilder(
        listenable: widget.preferences,
        builder: (context, _) {
          final language = widget.preferences.language;
          return MaterialApp(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(urdu: language == AppLanguage.urdu),
            themeMode: ThemeMode.light,
            locale: language.locale,
            supportedLocales: AppLanguage.supportedLocales,
            // Includes the widgets and Cupertino delegates the Urdu locale also needs.
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            navigatorKey: _navigatorKey,
            initialRoute: AppRoutes.splash,
            onGenerateRoute: AppRoutes.onGenerateRoute,
            builder: (context, child) =>
                AppLockGate(lock: widget.lock, navigatorKey: _navigatorKey, child: child!),
          );
        },
      ),
    );
  }
}
