import '../../models/child.dart';
import '../../models/measurement.dart';
import '../who/who_calculator.dart';

/// One child with all of their visits, as exported.
typedef ChildVisits = ({Child child, List<Measurement> visits});

/// The columns of the CSV export, in order.
const csvColumns = [
  'child_id',
  'sex',
  'age_months',
  'measured_on',
  'height_cm',
  'height_method',
  'weight_kg',
  'muac_cm',
  'bmi',
  'oedema',
  'z_height_for_age',
  'z_weight_for_age',
  'z_weight_for_height',
  'z_bmi_for_age',
  'who_reference',
  'who_result',
  'measurement_needs_check',
];

/// One CSV cell: quoted when it holds a comma, quote or line break.
///
/// A leading `=`, `+`, `-` or `@` would be run as a formula by a spreadsheet,
/// so such text gets a leading apostrophe. The numbers in the export are
/// written without going through this, so negative z-scores stay numeric.
String csvText(String value) {
  var v = value;
  if (v.isNotEmpty && '=+-@\t\r'.contains(v[0])) v = "'$v";
  if (v.contains(RegExp('[",\r\n]'))) v = '"${v.replaceAll('"', '""')}"';
  return v;
}

String _num(double? v, [int decimals = 2]) =>
    v == null || v.isNaN ? '' : v.toStringAsFixed(decimals);

/// Every visit of every child as CSV text, one row per visit, newest child first
/// as given and visits oldest first.
///
/// Meant for analysis in a spreadsheet, so it is always in English and uses
/// plain numbers (a dot as the decimal mark). Children appear only by their
/// anonymised ID. Names, dates of birth and free-text notes are left out on purpose:
/// they could identify a child once the file leaves the phone. Age is given in months.
String buildMeasurementsCsv(WhoCalculator who, List<ChildVisits> data) {
  final out = StringBuffer()..write('${csvColumns.join(',')}\r\n');
  for (final (:child, :visits) in data) {
    final sorted = [...visits]
      ..sort((a, b) => a.measuredOn.compareTo(b.measuredOn));
    for (final m in sorted) {
      final assessment = who.assessVisit(child, m);
      final z = assessment.zScores;
      out.write(
        [
          csvText(child.code),
          child.sex.name,
          _num(z.ageMonths, 1),
          dateOnlyString(m.measuredOn),
          _num(m.heightCm, 1),
          m.heightMethod?.name ?? '',
          _num(m.weightKg),
          _num(m.muacCm),
          _num(m.bmi),
          m.oedema ? 'yes' : 'no',
          _num(z.hfa),
          _num(z.wfa),
          _num(z.wfh),
          _num(z.bfa),
          csvText(z.reference.label),
          csvText(assessment.headline),
          assessment.hasImplausible ? 'yes' : 'no',
        ].join(','),
      );
      out.write('\r\n');
    }
  }
  return out.toString();
}
