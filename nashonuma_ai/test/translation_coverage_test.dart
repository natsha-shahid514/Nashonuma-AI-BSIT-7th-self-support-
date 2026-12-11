import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:nashonuma_ai/core/ml/screening_service.dart';
import 'package:nashonuma_ai/core/who/who_calculator.dart';
import 'package:nashonuma_ai/l10n/translate.dart';
import 'package:nashonuma_ai/l10n/urdu_strings.dart';
import 'package:nashonuma_ai/models/measurement.dart';
import 'package:nashonuma_ai/screens/dashboard/dashboard_screen.dart';
import 'package:nashonuma_ai/screens/shell/main_shell.dart';
import 'package:nashonuma_ai/utils/app_strings.dart';

final _literal = RegExp(r"'((?:[^'\\]|\\.)*)'");
final _placeholder = RegExp(r'\{[A-Za-z0-9_]+\}');

/// Dart source text of a string literal -> the string it holds.
String _unescape(String s) => s
    .replaceAll(r"\'", "'")
    .replaceAll(r'\n', '\n')
    .replaceAll(r'\$', r'$');

/// Every English string passed to `tr(...)` anywhere under `lib/`, found by
/// reading the source. Adjacent literals (`'a' 'b'`) are joined as Dart does.
Set<String> _stringsPassedToTr() {
  final found = <String>{};
  final call = RegExp(r'(?<![A-Za-z_])(?:tr|translate)\(');
  for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.dart')) continue;
    final norm = file.path.replaceAll('\\', '/');
    if (norm.endsWith('l10n/translate.dart') || norm.endsWith('l10n/urdu_strings.dart')) continue;
    final src = file.readAsStringSync();
    for (final m in call.allMatches(src)) {
      // Find the matching close parenthesis, skipping over string literals.
      var depth = 1;
      var i = m.end;
      final literals = <({int start, int end, String text})>[];
      while (i < src.length && depth > 0) {
        final c = src[i];
        if (c == "'") {
          var j = i + 1;
          while (src[j] != "'") {
            if (src[j] == r'\') j++;
            j++;
          }
          literals.add((start: i, end: j + 1, text: src.substring(i + 1, j)));
          i = j + 1;
          continue;
        }
        if (c == '(') depth++;
        if (c == ')') depth--;
        i++;
      }
      final body = src.substring(m.end, i);
      var k = 0;
      while (k < literals.length) {
        var text = literals[k].text;
        final groupStart = literals[k].start;
        var end = literals[k].end;
        // Implicit concatenation: only whitespace between two literals.
        while (k + 1 < literals.length && src.substring(end, literals[k + 1].start).trim().isEmpty) {
          text += literals[k + 1].text;
          end = literals[k + 1].end;
          k++;
        }
        k++;
        final after = src.substring(end, m.end + body.length).trimLeft();
        // A literal followed by ':' is a map key, unless it is the "then" side of `cond ? 'a' : 'b'`.
        final before = src.substring(0, groupStart).trimRight();
        final isMapKey = after.startsWith(':') && !before.endsWith('?');
        final isInterpolated = text.contains(r'$') && !text.contains(r'\$');
        final hasWords = text == ', ' || RegExp('[A-Za-z]').hasMatch(text.replaceAll(_placeholder, ''));
        if (isMapKey || isInterpolated || !hasWords) continue;
        found.add(_unescape(text));
      }
    }
  }
  return found;
}

/// Strings that reach `tr` through a variable: enum labels, constants, and the
/// category names built in the classifier.
Set<String> _dynamicStrings() {
  final s = <String>{
    for (final i in GrowthIndicator.values) ...[i.label, i.detects],
    for (final r in WhoReference.values) r.label,
    for (final b in BmiStatus.values) ...[b.label, b.phrase],
    for (final v in ScreeningVariant.values) v.inputs,
    for (final u in ScreeningUnavailable.values) u.message,
    for (final h in HeightMethod.values) h.description,
    for (final t in AppTab.values) t.label,
    AppStrings.disclaimerTitle,
    AppStrings.disclaimer,
    AppStrings.institution,
    // Dashboard getting-started steps.
    'Register a child',
    'Anonymised ID, date of birth and sex',
    'Record measurements',
    'Height or length, weight and MUAC',
    'Review the screening',
    'WHO z-scores with AI support',
    // Shown instead of a chart when the child is older than the WHO tables.
    'WHO has no weight-for-age reference above 10 years. Use BMI-for-age instead.',
    'This child is older than the WHO reference ages.',
    greetingFor(DateTime(2024, 1, 1, 8)),
    greetingFor(DateTime(2024, 1, 1, 13)),
    greetingFor(DateTime(2024, 1, 1, 20)),
  };
  // Display strings in the classifier and the chart builder.
  for (final path in ['lib/core/who/nutrition_status.dart', 'lib/core/who/growth_chart_data.dart']) {
    final lines = File(path).readAsLinesSync();
    for (final line in lines) {
      final t = line.trim();
      if (t.startsWith('//') || t.startsWith('import') || t.startsWith('///')) continue;
      for (final m in _literal.allMatches(line)) {
        final text = _unescape(m.group(1)!);
        if (RegExp(r'^[A-Z][A-Za-z ,:\-/()0–19]+$').hasMatch(text) && text.contains(' ') || text == 'Normal' || text == 'Overweight' || text == 'Thinness' || text == 'Obese' || text == 'Obesity' || text == 'Stunted' || text == 'Underweight') {
          s.add(text);
        }
      }
    }
  }
  // Each model carries the sentence describing its label.
  for (final v in ScreeningVariant.values) {
    final json = jsonDecode(File('assets/models/${v.fileName}').readAsStringSync()) as Map<String, dynamic>;
    s.add((json['meta'] as Map<String, dynamic>)['label_definition'] as String);
  }
  return s;
}

Set<String> _placeholdersIn(String s) => _placeholder.allMatches(s).map((m) => m.group(0)!).toSet();

void main() {
  test('every string shown through tr() has an Urdu translation', () {
    final strings = {..._stringsPassedToTr(), ..._dynamicStrings()};
    expect(strings.length, greaterThan(200), reason: 'the scan should find the app\'s strings');
    final missing = strings.where((s) => !urduStrings.containsKey(s)).toList()..sort();
    expect(missing, isEmpty, reason: 'add these to lib/l10n/urdu_strings.dart');
  });

  test('translations keep the same {placeholders} as the English text', () {
    final mismatched = [
      for (final e in urduStrings.entries)
        if (!_placeholdersIn(e.key).containsAll(_placeholdersIn(e.value)) ||
            !_placeholdersIn(e.value).containsAll(_placeholdersIn(e.key)))
          e.key,
    ];
    expect(mismatched, isEmpty);
  });

  test('no translation is empty or left identical to English (except abbreviations)', () {
    const sameInBoth = {'MUAC', 'BMI'};
    for (final e in urduStrings.entries) {
      expect(e.value.trim(), isNotEmpty, reason: e.key);
      if (!sameInBoth.contains(e.key)) expect(e.value, isNot(e.key), reason: 'untranslated: ${e.key}');
    }
  });

  test('the dictionary holds no unused entries', () {
    final used = {..._stringsPassedToTr(), ..._dynamicStrings()};
    final stale = urduStrings.keys.where((k) => !used.contains(k)).toList()..sort();
    expect(stale, isEmpty, reason: 'remove these from lib/l10n/urdu_strings.dart');
  });

  test('translate fills placeholders and falls back to English', () {
    const ur = Locale('ur');
    const en = Locale('en');
    expect(translate(ur, '{n} months', {'n': 5}), '5 ماہ');
    expect(translate(en, '{n} months', {'n': 5}), '5 months');
    expect(translate(ur, 'Not in the dictionary {x}', {'x': 1}), 'Not in the dictionary 1');
  });
}
