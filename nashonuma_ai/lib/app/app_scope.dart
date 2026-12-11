import 'package:material_ui/material_ui.dart';

import '../core/ml/screening_service.dart';
import '../core/who/who_calculator.dart';
import '../data/child_repository.dart';
import '../data/measurement_repository.dart';
import '../services/app_lock_service.dart';
import '../services/preferences_service.dart';
import '../services/reminder_service.dart';
import '../services/report_exporter.dart';

/// Makes app-wide services available to every screen:
/// `AppScope.of(context).preferences`, `.children`, `.measurements`, `.lock`, `.who`, `.screening`, `.reminders`, `.exporter`.
///
/// More services (WHO calculator, ML model) are added here in later phases.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.preferences,
    required this.children,
    required this.measurements,
    required this.lock,
    required this.who,
    required this.screening,
    required this.reminders,
    required this.exporter,
    required super.child,
  });

  final PreferencesService preferences;
  final ChildRepository children;
  final MeasurementRepository measurements;
  final AppLockService lock;
  final WhoCalculator who;
  final ScreeningService screening;
  final ReminderService reminders;
  final ReportExporter exporter;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found above this context');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      preferences != oldWidget.preferences ||
      children != oldWidget.children ||
      measurements != oldWidget.measurements ||
      lock != oldWidget.lock ||
      who != oldWidget.who ||
      screening != oldWidget.screening ||
      reminders != oldWidget.reminders ||
      exporter != oldWidget.exporter;
}
