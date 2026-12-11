import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/app_database.dart';
import 'data/child_repository.dart';
import 'data/measurement_repository.dart';
import 'services/preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final preferences = await PreferencesService.create();
  final database = await AppDatabase.open();
  runApp(NashonumaApp(
    preferences: preferences,
    children: SqliteChildRepository(database),
    measurements: SqliteMeasurementRepository(database),
  ));
}
