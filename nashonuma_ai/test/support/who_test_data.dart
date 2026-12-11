import 'dart:io';

import 'package:nashonuma_ai/core/who/who_calculator.dart';
import 'package:nashonuma_ai/core/who/who_tables.dart';

/// The real WHO calculator, loaded from the bundled table files on disk.
///
/// Read synchronously so it also works inside widget tests (fake async).
/// Tests run from the project folder, so the asset path is relative.
final WhoCalculator testWho = WhoCalculator(WhoTables.fromTexts({
  for (final t in WhoTable.values) t: File('${WhoTables.assetDir}/${t.fileName}').readAsStringSync(),
}));
