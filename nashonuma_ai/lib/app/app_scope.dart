import 'package:material_ui/material_ui.dart';

import '../data/child_repository.dart';
import '../data/measurement_repository.dart';
import '../services/app_lock_service.dart';
import '../services/preferences_service.dart';

/// Makes app-wide services available to every screen:
/// `AppScope.of(context).preferences`, `.children`, `.measurements`, `.lock`.
///
/// More services (WHO calculator, ML model) are added here in later phases.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.preferences,
    required this.children,
    required this.measurements,
    required this.lock,
    required super.child,
  });

  final PreferencesService preferences;
  final ChildRepository children;
  final MeasurementRepository measurements;
  final AppLockService lock;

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
      lock != oldWidget.lock;
}
