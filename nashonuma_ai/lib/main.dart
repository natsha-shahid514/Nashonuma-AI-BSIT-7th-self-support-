import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/ml/screening_service.dart';
import 'core/who/who_calculator.dart';
import 'core/who/who_tables.dart';
import 'data/app_database.dart';
import 'data/child_repository.dart';
import 'data/measurement_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'services/app_lock_service.dart';
import 'services/notification_scheduler.dart';
import 'services/preferences_service.dart';
import 'services/reminder_service.dart';
import 'services/report_exporter.dart';
import 'services/secure_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Month and day names for the languages the app can be shown in.
  await initializeDateFormatting('en');
  await initializeDateFormatting('ur');
  final preferences = await PreferencesService.create();
  final lock = AppLockService(await SharedPreferences.getInstance());
  await SecureScreen.apply(lock.secureScreen);
  final who = WhoCalculator(await WhoTables.loadFromAssets(rootBundle));
  final screening = await ScreeningService.loadFromAssets(rootBundle);
  final scheduler = LocalNotificationScheduler();
  await scheduler.initialize();
  final reminders = ReminderService(await SharedPreferences.getInstance(), scheduler);
  // Put scheduled reminders back in step with the saved settings and language.
  try {
    await reminders.refresh(preferences.language.locale);
  } catch (_) {
    // A reminder that cannot be scheduled must never stop the app from starting.
  }
  // Report files from earlier exports hold child data, so clear them out.
  await const SystemReportExporter().cleanUp().catchError((Object _) {});
  final database = await AppDatabase.open();
  runApp(NashonumaApp(
    preferences: preferences,
    children: SqliteChildRepository(database),
    measurements: SqliteMeasurementRepository(database),
    lock: lock,
    who: who,
    screening: screening,
    reminders: reminders,
  ));
}
