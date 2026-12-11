import 'package:flutter/services.dart';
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
import 'services/preferences_service.dart';
import 'services/secure_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final preferences = await PreferencesService.create();
  final lock = AppLockService(await SharedPreferences.getInstance());
  await SecureScreen.apply(lock.secureScreen);
  final who = WhoCalculator(await WhoTables.loadFromAssets(rootBundle));
  final screening = await ScreeningService.loadFromAssets(rootBundle);
  final database = await AppDatabase.open();
  runApp(NashonumaApp(
    preferences: preferences,
    children: SqliteChildRepository(database),
    measurements: SqliteMeasurementRepository(database),
    lock: lock,
    who: who,
    screening: screening,
  ));
}
