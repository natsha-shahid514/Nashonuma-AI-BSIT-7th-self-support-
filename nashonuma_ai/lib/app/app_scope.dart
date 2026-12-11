import 'package:material_ui/material_ui.dart';

import '../services/preferences_service.dart';

/// Makes app-wide services available to every screen:
/// `AppScope.of(context).preferences`.
///
/// More services (database, WHO calculator, ML model) are added here in later phases.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.preferences, required super.child});

  final PreferencesService preferences;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found above this context');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => preferences != oldWidget.preferences;
}
