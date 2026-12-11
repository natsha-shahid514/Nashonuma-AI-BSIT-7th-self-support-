import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../models/child.dart';
import '../utils/app_strings.dart';
import '../utils/age.dart';
import 'translate.dart';

/// A date in the app's language, e.g. "5 Mar 2026" or "5 مارچ 2026".
///
/// Urdu month names need `initializeDateFormatting('ur')` first (done in
/// `main`); digits stay Western so they match the measurement fields.
String formatDate(BuildContext context, DateTime date, [String pattern = 'd MMM y']) =>
    DateFormat(pattern, Localizations.localeOf(context).languageCode).format(date);

/// The weekday's name in the app's language; [weekday] is 1 (Monday) to 7 (Sunday).
String weekdayName(BuildContext context, int weekday) =>
    // 1 January 2024 was a Monday.
    formatDate(context, DateTime(2024, 1, weekday), 'EEEE');

/// "12 days", "8 months" or "3 y 4 m", in the app's language.
String ageLabel(BuildContext context, Age age) {
  if (age.years == 0 && age.months == 0) {
    return context.tr(age.days == 1 ? '{n} day' : '{n} days', {'n': age.days});
  }
  if (age.years == 0) {
    return context.tr(age.months == 1 ? '{n} month' : '{n} months', {'n': age.months});
  }
  return context.tr('{years} y {months} m', {'years': age.years, 'months': age.months});
}

/// The app's name: Latin script in English mode, Urdu script in Urdu mode.
String appNameText(BuildContext context) => context.isUrdu ? AppStrings.appNameUrdu : AppStrings.appName;

/// "Boy · لڑکا" in English mode (the app's bilingual style), just "لڑکا" in Urdu mode.
String sexLabel(BuildContext context, Sex sex, {bool bilingual = true}) {
  if (context.isUrdu) return sex.urdu;
  return bilingual ? '${sex.label} · ${sex.urdu}' : sex.label;
}
