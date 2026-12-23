import '../l10n/translate.dart' show Translator, englishText;
import '../utils/age.dart';
import 'child.dart';
import 'measurement.dart';

/// Hard limits and plausibility checks for measurement entry.
///
/// Errors block saving (impossible values). Warnings ask the user to check a
/// value but allow saving, because unusual is not the same as wrong.
abstract final class MeasurementLimits {
  static const heightMin = 35.0, heightMax = 220.0;
  static const weightMin = 0.5, weightMax = 200.0;
  static const muacMin = 5.0, muacMax = 45.0;

  /// MUAC cut-offs for acute malnutrition apply to this age range.
  static const muacMinMonths = 6, muacMaxMonths = 59;
}

/// Parses user input such as "92.4" or "92,4". Returns null for blank or invalid text.
double? parseMeasure(String text) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

/// Checks one numeric field. Blank is allowed (fields are optional individually).
String? validateMeasureField(
  String text, {
  required double min,
  required double max,
  required String unit,
  Translator tr = englishText,
}) {
  if (text.trim().isEmpty) return null;
  final v = parseMeasure(text);
  if (v == null) return tr('Enter a number');
  if (v < min || v > max) {
    return tr('Must be between {min} and {max} {unit}',
        {'min': formatMeasure(min), 'max': formatMeasure(max), 'unit': unit});
  }
  return null;
}

/// Checks the visit date against the child's birth date and today.
String? validateMeasuredOn(DateTime? date, Child child, DateTime today, {Translator tr = englishText}) {
  if (date == null) return tr('Enter the measurement date');
  final d = dateOnly(date);
  if (d.isAfter(dateOnly(today))) return tr('Date cannot be in the future');
  if (d.isBefore(child.dateOfBirth)) return tr('Date is before the child\'s date of birth');
  if (Age.between(child.dateOfBirth, d).years >= Age.maxYears) {
    return tr('The child was over {years} years on this date', {'years': Age.maxYears});
  }
  return null;
}

/// Things worth double-checking before saving [m].
///
/// [previous] is the child's most recent earlier measurement, if any.
List<String> measurementWarnings(
  Measurement m,
  Child child,
  Measurement? previous, {
  Translator tr = englishText,
}) {
  final warnings = <String>[];
  final ageMonths = Age.between(child.dateOfBirth, m.measuredOn).totalMonths;

  final method = m.heightMethod;
  if (m.heightCm != null && method != null && method != HeightMethod.recommendedFor(ageMonths)) {
    warnings.add(ageMonths < 24
        ? tr('WHO recommends measuring length lying down for children under 2 years.')
        : tr('WHO recommends measuring standing height from 2 years of age.'));
  }

  if (m.muacCm != null &&
      (ageMonths < MeasurementLimits.muacMinMonths || ageMonths > MeasurementLimits.muacMaxMonths)) {
    warnings.add(tr('MUAC screening cut-offs apply to children aged 6–59 months; this child was {months} months old.',
        {'months': ageMonths}));
  }

  if (previous != null) {
    final ph = previous.heightCm, h = m.heightCm;
    // Allow for the 0.7 cm difference between lying and standing measurements.
    if (ph != null && h != null && h < ph - 1.5) {
      warnings.add(tr(
          'Height is {diff} cm less than at the previous visit ({previous} cm). Children do not get shorter; please re-measure.',
          {'diff': formatMeasure(ph - h), 'previous': formatMeasure(ph)}));
    }
    final pw = previous.weightKg, w = m.weightKg;
    if (pw != null && w != null && (w - pw).abs() > pw * 0.2) {
      warnings.add(tr(
          'Weight changed by more than 20% since the previous visit ({previous} kg). Please check the scale reading.',
          {'previous': formatMeasure(pw, decimals: 2)}));
    }
  }
  return warnings;
}
