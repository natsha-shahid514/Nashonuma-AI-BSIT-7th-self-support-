import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'lms.dart';

/// The WHO reference tables the app uses. Files are the WHO's own tables,
/// copied unchanged from the `anthro` and `anthroplus` packages.
enum WhoTable {
  /// Length/height-for-age, 0-5 years (by day).
  lenanthro,

  /// Weight-for-age, 0-5 years (by day).
  weianthro,

  /// BMI-for-age, 0-5 years (by day).
  bmianthro,

  /// MUAC-for-age, 3-59 months (by day).
  acanthro,

  /// Weight-for-length, 45-110 cm (by 0.1 cm).
  wflanthro,

  /// Weight-for-height, 65-120 cm (by 0.1 cm).
  wfhanthro,

  /// Height-for-age, 5-19 years (by month).
  hfawho2007,

  /// Weight-for-age, 5-10 years (by month).
  wfawho2007,

  /// BMI-for-age, 5-19 years (by month).
  bfawho2007;

  String get fileName => '$name.txt';

  /// Length/height tables are keyed in tenths of a cm, the rest by age.
  bool get keyedByTenthsOfCm => this == wflanthro || this == wfhanthro;
}

/// WHO sex coding used in the tables: 1 = male, 2 = female.
typedef WhoSex = int;

/// All WHO LMS tables, loaded once and looked up by sex and age/length.
class WhoTables {
  WhoTables._(this._tables);

  /// Where the tables are bundled (declared in pubspec.yaml).
  static const assetDir = 'assets/who';

  /// Builds the tables from the text of each file (used by tests).
  factory WhoTables.fromTexts(Map<WhoTable, String> texts) {
    final missing = WhoTable.values.where((t) => !texts.containsKey(t));
    if (missing.isNotEmpty) {
      throw ArgumentError('Missing WHO tables: ${missing.map((t) => t.fileName).join(', ')}');
    }
    return WhoTables._({for (final t in WhoTable.values) t: _parse(t, texts[t]!)});
  }

  /// Loads every table from the app's bundled assets.
  static Future<WhoTables> loadFromAssets(AssetBundle bundle) async {
    final texts = <WhoTable, String>{};
    for (final t in WhoTable.values) {
      texts[t] = await bundle.loadString('$assetDir/${t.fileName}');
    }
    return WhoTables.fromTexts(texts);
  }

  final Map<WhoTable, Map<int, Lms>> _tables;

  static int _key(int sex, int x) => sex * 100000 + x;

  /// Row for [sex] at [x]: age in days (0-5 y tables), age in whole months
  /// (5-19 y tables) or length/height in tenths of a cm (weight-for-length/height).
  Lms? at(WhoTable table, WhoSex sex, int x) => _tables[table]![_key(sex, x)];

  static Map<int, Lms> _parse(WhoTable table, String text) {
    final lines = const LineSplitter().convert(text.replaceFirst('﻿', ''));
    final header = lines.first.trim().split('\t');
    final iL = header.indexOf('l'), iM = header.indexOf('m'), iS = header.indexOf('s');
    if (iL < 0 || iM < 0 || iS < 0) {
      throw FormatException('${table.fileName}: header must contain l, m and s columns');
    }
    final rows = <int, Lms>{};
    for (final line in lines.skip(1)) {
      if (line.trim().isEmpty) continue;
      final c = line.trim().split('\t');
      final sex = int.parse(c[0]);
      final x = double.parse(c[1]);
      final key = _key(sex, table.keyedByTenthsOfCm ? (x * 10).round() : x.toInt());
      rows[key] = Lms(double.parse(c[iL]), double.parse(c[iM]), double.parse(c[iS]));
    }
    return rows;
  }
}
