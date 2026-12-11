import 'dart:typed_data';

import 'package:flutter/services.dart' show AssetBundle;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../l10n/translate.dart';
import '../../models/child.dart';
import '../../models/measurement.dart';
import '../../utils/age.dart';
import '../../utils/app_strings.dart';
import '../ml/screening_service.dart';
import '../who/growth_chart_data.dart';
import '../who/growth_curves.dart';
import '../who/nutrition_status.dart';
import '../who/who_calculator.dart';

/// The fonts the report is drawn with. The PDF needs its own copies: unlike
/// the screen, it cannot use the phone's fonts. Noto Sans covers Latin text and
/// Noto Naskh Arabic covers Urdu.
class ReportFonts {
  const ReportFonts({
    required this.sans,
    required this.sansBold,
    required this.naskh,
    required this.naskhBold,
  });

  final pw.Font sans, sansBold, naskh, naskhBold;

  static const _dir = 'assets/fonts';

  static Future<ReportFonts> load(AssetBundle bundle) async {
    Future<pw.Font> font(String name) async =>
        pw.Font.ttf(await bundle.load('$_dir/$name'));
    return ReportFonts(
      sans: await font('NotoSans-Regular.ttf'),
      sansBold: await font('NotoSans-Bold.ttf'),
      naskh: await font('NotoNaskhArabic-Regular.ttf'),
      naskhBold: await font('NotoNaskhArabic-Bold.ttf'),
    );
  }
}

/// Where the PDF report's colours come from. Results are also written out in
/// words, so colour is never the only signal.
abstract final class _Palette {
  static const primary = PdfColor.fromInt(0xFF0F6E5B);
  static const text = PdfColor.fromInt(0xFF1F2933);
  static const muted = PdfColor.fromInt(0xFF5F6C76);
  static const line = PdfColor.fromInt(0xFFD5DCE1);
  static const band = PdfColor.fromInt(0xFFF1F5F4);

  static PdfColor severity(Severity s) => switch (s) {
    Severity.normal => const PdfColor.fromInt(0xFF2E7D32),
    Severity.watch => const PdfColor.fromInt(0xFFB26A00),
    Severity.moderate => const PdfColor.fromInt(0xFFC4560A),
    Severity.severe => const PdfColor.fromInt(0xFFB3261E),
  };
}

final _urduLetters = RegExp(r'[\u0600-\u06FF]');
final _latinRun = RegExp(r'[A-Za-z][A-Za-z0-9\-/.]*');

bool _hasUrdu(String s) => _urduLetters.hasMatch(s);

/// Also swaps brackets, which the library does not mirror in right-to-left text.
String _reverseLatinRuns(String s) => s
    .replaceAllMapped(_latinRun, (m) => m.group(0)!.split('').reversed.join())
    .replaceAllMapped(RegExp('[()]'), (m) => m.group(0) == '(' ? ')' : '(');

String _unit(GrowthIndicator i) => switch (i) {
  GrowthIndicator.hfa => 'cm',
  GrowthIndicator.wfa => 'kg',
  _ => 'kg/m²',
};

String _z(double? z) => z == null || z.isNaN ? '–' : z.toStringAsFixed(2);

/// Builds the PDF growth report for one child: the latest WHO result, every
/// visit, growth charts and the screening disclaimer.
///
/// The report is in [locale]'s language; Urdu is laid out right to left.
/// [generatedOn] is the date printed on it (and lets tests fix the date).
Future<Uint8List> buildChildReport({
  required Child child,
  required List<Measurement> visits,
  required WhoCalculator who,
  required ScreeningService screening,
  required ReportFonts fonts,
  required Locale locale,
  required DateTime generatedOn,
}) async {
  assert(visits.isNotEmpty, 'A report needs at least one visit');
  final urdu = locale.languageCode == 'ur';
  String tr(String english, [Map<String, Object>? args]) =>
      translate(locale, english, args);
  String date(DateTime d) =>
      DateFormat('d MMM y', locale.languageCode).format(d);
  final dir = urdu ? pw.TextDirection.rtl : pw.TextDirection.ltr;

  final sorted = [...visits]
    ..sort((a, b) => a.measuredOn.compareTo(b.measuredOn));
  final latest = sorted.last;
  final assessments = [for (final m in sorted) who.assessVisit(child, m)];
  final latestAssessment = assessments.last;
  final latestAge = Age.between(child.dateOfBirth, latest.measuredOn);

  String ageText(Age age) {
    if (age.years == 0 && age.months == 0) {
      return tr(age.days == 1 ? '{n} day' : '{n} days', {'n': age.days});
    }
    if (age.years == 0) {
      return tr(age.months == 1 ? '{n} month' : '{n} months', {
        'n': age.months,
      });
    }
    return tr('{years} y {months} m', {
      'years': age.years,
      'months': age.months,
    });
  }

  String sexText(Sex sex) => urdu ? sex.urdu : sex.label;

  // ---- building blocks ----------------------------------------------------

  /// Draws [value], working around how the PDF library lays out right-to-left
  /// text: it reverses Latin letters. Text with no Urdu letters is drawn left to
  /// right; in text that mixes Urdu with words like BMI or MUAC, those words are
  /// written backwards first so they come out right.
  pw.Widget text(String value, {pw.TextStyle? style, pw.TextAlign? textAlign}) {
    if (!urdu) return pw.Text(value, style: style, textAlign: textAlign);
    if (!_hasUrdu(value)) {
      return pw.Text(
        value,
        style: style,
        textAlign: textAlign ?? pw.TextAlign.right,
        textDirection: pw.TextDirection.ltr,
      );
    }
    return pw.Text(
      _reverseLatinRuns(value),
      style: style,
      textAlign: textAlign,
    );
  }

  pw.Widget numeric(
    String value, {
    pw.TextStyle? style,
    pw.TextAlign align = pw.TextAlign.center,
  }) => pw.Text(
    value,
    style: style,
    textAlign: align,
    textDirection: pw.TextDirection.ltr,
  );

  pw.Widget heading(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
    child: text(
      title,
      style: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        fontSize: 12.5,
        color: _Palette.primary,
      ),
    ),
  );

  pw.Widget field(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 92,
          child: text(label, style: const pw.TextStyle(color: _Palette.muted)),
        ),
        pw.Expanded(child: text(value)),
      ],
    ),
  );

  /// Table rows keep the same order in both languages; in Urdu they run right to left.
  pw.TableRow row(List<pw.Widget> cells, {pw.BoxDecoration? decoration}) =>
      pw.TableRow(
        decoration: decoration,
        children: urdu ? cells.reversed.toList() : cells,
      );

  Map<int, pw.TableColumnWidth> widths(List<pw.TableColumnWidth> w) => {
    for (var i = 0; i < w.length; i++) i: urdu ? w[w.length - 1 - i] : w[i],
  };

  pw.Widget cell(pw.Widget child, {bool header = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    child: header
        ? pw.DefaultTextStyle(
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            child: child,
          )
        : child,
  );

  final tableBorder = pw.TableBorder(
    horizontalInside: const pw.BorderSide(color: _Palette.line, width: 0.5),
    bottom: const pw.BorderSide(color: _Palette.line, width: 0.5),
    top: const pw.BorderSide(color: _Palette.line, width: 0.5),
  );
  const headerBox = pw.BoxDecoration(color: _Palette.band);

  // ---- sections -----------------------------------------------------------

  pw.Widget childDetails() => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      field(tr('Child ID'), child.code),
      field(tr('Sex'), sexText(child.sex)),
      field(
        tr('Date of birth'),
        child.dobEstimated
            ? '${date(child.dateOfBirth)} (${tr('estimated')})'
            : date(child.dateOfBirth),
      ),
      field(
        tr('Latest visit'),
        tr('{date} · age {age}', {
          'date': date(latest.measuredOn),
          'age': ageText(latestAge),
        }),
      ),
      if (child.notes != null && child.notes!.trim().isNotEmpty)
        field(tr('Notes'), child.notes!.trim()),
    ],
  );

  pw.Widget latestResult() {
    final color = _Palette.severity(latestAssessment.severity);
    final indicators = latestAssessment.indicators;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: _Palette.band,
            // The bar is on the start side: left in English, right in Urdu.
            border: pw.Border(
              left: urdu
                  ? pw.BorderSide.none
                  : pw.BorderSide(color: color, width: 4),
              right: urdu
                  ? pw.BorderSide(color: color, width: 4)
                  : pw.BorderSide.none,
            ),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              text(
                tr('Screening result'),
                style: const pw.TextStyle(color: _Palette.muted, fontSize: 9),
              ),
              pw.SizedBox(height: 2),
              text(
                tr(latestAssessment.headline),
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 14,
                  color: color,
                ),
              ),
              if (latestAssessment.otherConcerns.isNotEmpty) ...[
                pw.SizedBox(height: 3),
                text(
                  tr('Also: {concerns}', {
                    'concerns': latestAssessment.otherConcerns
                        .map(tr)
                        .join(tr(', ')),
                  }),
                ),
              ],
              if (latestAssessment.hasImplausible) ...[
                pw.SizedBox(height: 3),
                text(
                  tr(
                    'Some z-scores are biologically implausible, which usually means a measurement or date was '
                    'entered wrongly. Please re-measure and correct this visit.',
                  ),
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ],
            ],
          ),
        ),
        pw.SizedBox(height: 4),
        text(
          tr('Reference: {label}', {
            'label': tr(latestAssessment.zScores.reference.label),
          }),
          style: const pw.TextStyle(color: _Palette.muted, fontSize: 9),
        ),
        pw.SizedBox(height: 6),
        if (indicators.isNotEmpty)
          pw.Table(
            border: tableBorder,
            columnWidths: widths(const [
              pw.FlexColumnWidth(3),
              pw.FlexColumnWidth(1.3),
              pw.FlexColumnWidth(2.4),
            ]),
            children: [
              row([
                cell(text(tr('Indicator')), header: true),
                cell(
                  text(tr('Z-score'), textAlign: pw.TextAlign.center),
                  header: true,
                ),
                cell(text(tr('Result')), header: true),
              ], decoration: headerBox),
              for (final r in indicators)
                row([
                  cell(
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        text(tr(r.indicator.label)),
                        text(
                          tr(r.indicator.detects),
                          style: const pw.TextStyle(
                            color: _Palette.muted,
                            fontSize: 8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  cell(
                    r.indicator == GrowthIndicator.muac && r.valueCm != null
                        ? pw.Column(
                            children: [
                              numeric(
                                '${formatMeasure(r.valueCm!, decimals: 1)} cm',
                              ),
                              if (r.z != null)
                                numeric(
                                  'z ${_z(r.z)}',
                                  style: const pw.TextStyle(
                                    fontSize: 8,
                                    color: _Palette.muted,
                                  ),
                                ),
                            ],
                          )
                        : numeric(_z(r.z)),
                  ),
                  cell(
                    text(
                      tr(r.category),
                      style: pw.TextStyle(
                        color: _Palette.severity(r.severity),
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ]),
            ],
          ),
      ],
    );
  }

  pw.Widget aiScreening() {
    final result = screening.screen(child, latest, latestAssessment);
    final lines = <pw.Widget>[
      if (!result.isAvailable)
        text(
          tr(result.unavailable!.message),
          style: const pw.TextStyle(fontSize: 9),
        )
      else
        for (final p in result.predictions)
          text(
            tr('Using {inputs}: {status} ({percent}%)', {
              'inputs': tr(p.variant.inputs),
              'status': tr(p.predicted.phrase),
              'percent': (p.confidence * 100).round(),
            }),
          ),
    ];
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        text(
          tr('Provisional'),
          style: const pw.TextStyle(color: _Palette.muted, fontSize: 9),
        ),
        pw.SizedBox(height: 2),
        ...lines,
        pw.SizedBox(height: 3),
        text(
          tr(
            'A second opinion from a small model trained on U.S. survey data. It supports, but never replaces, '
            'the WHO result above.',
          ),
          style: const pw.TextStyle(color: _Palette.muted, fontSize: 8.5),
        ),
      ],
    );
  }

  pw.Widget visitTable() {
    pw.Widget head(String t) => cell(
      numeric(t, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      header: true,
    );
    return pw.DefaultTextStyle(
      style: const pw.TextStyle(fontSize: 8.5),
      child: pw.Table(
        border: tableBorder,
        columnWidths: widths(const [
          pw.FlexColumnWidth(2.1),
          pw.FlexColumnWidth(1.7),
          pw.FlexColumnWidth(1.4),
          pw.FlexColumnWidth(1.3),
          pw.FlexColumnWidth(1.3),
          pw.FlexColumnWidth(1.1),
          pw.FlexColumnWidth(1.1),
          pw.FlexColumnWidth(1.1),
          pw.FlexColumnWidth(1.1),
          pw.FlexColumnWidth(3.2),
        ]),
        children: [
          row([
            cell(text(tr('Date')), header: true),
            cell(text(tr('Age')), header: true),
            head('cm'),
            head('kg'),
            head('MUAC'),
            head('HAZ'),
            head('WAZ'),
            head('WHZ'),
            head('BAZ'),
            cell(text(tr('Result')), header: true),
          ], decoration: headerBox),
          for (var i = sorted.length - 1; i >= 0; i--)
            row([
              cell(
                text(
                  date(sorted[i].measuredOn),
                  textAlign: urdu ? pw.TextAlign.right : pw.TextAlign.left,
                ),
              ),
              cell(
                text(
                  ageText(Age.between(child.dateOfBirth, sorted[i].measuredOn)),
                ),
              ),
              cell(
                numeric(
                  sorted[i].heightCm == null
                      ? '–'
                      : formatMeasure(sorted[i].heightCm!),
                ),
              ),
              cell(
                numeric(
                  sorted[i].weightKg == null
                      ? '–'
                      : formatMeasure(sorted[i].weightKg!, decimals: 2),
                ),
              ),
              cell(
                numeric(
                  sorted[i].muacCm == null
                      ? '–'
                      : formatMeasure(sorted[i].muacCm!),
                ),
              ),
              cell(numeric(_z(assessments[i].zScores.hfa))),
              cell(numeric(_z(assessments[i].zScores.wfa))),
              cell(numeric(_z(assessments[i].zScores.wfh))),
              cell(numeric(_z(assessments[i].zScores.bfa))),
              cell(
                text(
                  tr(assessments[i].headline),
                  style: pw.TextStyle(
                    color: _Palette.severity(assessments[i].severity),
                  ),
                ),
              ),
            ]),
        ],
      ),
    );
  }

  /// A Stack is not allowed to break across pages (a Column or Padding is), so
  /// a chart and its title are never separated.
  pw.Widget unsplittable(pw.Widget child) =>
      pw.Stack(fit: pw.StackFit.passthrough, children: [child]);

  pw.Widget? chartFor(GrowthIndicator indicator) {
    final data = GrowthChartData.build(
      who,
      child,
      sorted,
      indicator,
      today: generatedOn,
    );
    if (data.unavailable != null || !data.hasPoints) return null;

    List<double> ticks(double lo, double hi, double step) {
      final out = <double>[];
      for (var v = (lo / step).ceil() * step; v <= hi + 1e-9; v += step) {
        out.add(double.parse(v.toStringAsFixed(4)));
      }
      return out;
    }

    final xStep = data.maxX - data.minX <= 3
        ? 0.5
        : (data.maxX - data.minX <= 8
              ? 1.0
              : (data.maxX - data.minX <= 12 ? 2.0 : 3.0));
    final yStep = ((data.maxY - data.minY) / 5)
        .ceilToDouble()
        .clamp(1, 1000)
        .toDouble();
    final xs = ticks(data.minX, data.maxX, xStep);
    final ys = ticks(data.minY, data.maxY, yStep);
    // FixedAxis draws its values as given, so the range must be covered by them.
    if (xs.isEmpty || ys.isEmpty) return null;

    PdfColor curveColor(double z) => z == 0
        ? _Palette.primary
        : (z.abs() >= 3
              ? const PdfColor.fromInt(0xFFB3261E)
              : const PdfColor.fromInt(0xFFC4560A));
    final axisStyle = pw.TextStyle(font: fonts.sans, fontSize: 7);
    final block = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          children: [
            text(
              tr(indicator.label),
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
            pw.SizedBox(width: 4),
            numeric(
              '(${_unit(indicator)})',
              style: pw.TextStyle(
                font: fonts.sansBold,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.SizedBox(
          height: 150,
          child: pw.Directionality(
            textDirection: pw.TextDirection.ltr,
            child: pw.Chart(
              grid: pw.CartesianGrid(
                xAxis: pw.FixedAxis<double>(
                  xs,
                  format: (v) => v == v.roundToDouble()
                      ? v.toStringAsFixed(0)
                      : v.toStringAsFixed(1),
                  textStyle: axisStyle,
                ),
                yAxis: pw.FixedAxis<double>(
                  ys,
                  format: (v) => v.toStringAsFixed(0),
                  textStyle: axisStyle,
                ),
              ),
              datasets: [
                for (final c in data.curves)
                  pw.LineDataSet(
                    drawPoints: false,
                    lineWidth: c.z == 0 ? 1.4 : 0.8,
                    color: curveColor(c.z),
                    data: [
                      for (final p in c.points)
                        pw.PointChartValue(p.ageYears, p.value),
                    ],
                  ),
                pw.LineDataSet(
                  color: _Palette.text,
                  lineWidth: 1.6,
                  pointSize: 3,
                  data: [
                    for (final p in data.points)
                      pw.PointChartValue(p.ageYears, p.value),
                  ],
                ),
              ],
            ),
          ),
        ),
        text(
          tr('Age (years)'),
          style: const pw.TextStyle(fontSize: 8, color: _Palette.muted),
        ),
      ],
    );
    return unsplittable(block);
  }

  pw.Widget legend() {
    pw.Widget item(PdfColor color, String label) => pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.Container(width: 14, height: 2, color: color),
        pw.SizedBox(width: 4),
        text(
          label,
          style: const pw.TextStyle(fontSize: 8.5, color: _Palette.muted),
        ),
        pw.SizedBox(width: 12),
      ],
    );
    return pw.Row(
      children: [
        item(_Palette.primary, tr('Median')),
        item(const PdfColor.fromInt(0xFFC4560A), '±2 SD'),
        item(const PdfColor.fromInt(0xFFB3261E), '±3 SD'),
        item(_Palette.text, tr('This child')),
      ],
    );
  }

  final charts = [for (final i in chartIndicators) chartFor(i)]
      .whereType<pw.Widget>()
      .toList();

  // ---- document -----------------------------------------------------------

  final doc = pw.Document(
    title: '${tr('Growth report')} ${child.code}',
    author: AppStrings.appName,
    creator: AppStrings.appName,
    theme: urdu
        ? pw.ThemeData.withFont(
            base: fonts.naskh,
            bold: fonts.naskhBold,
            fontFallback: [fonts.sans, fonts.sansBold],
          )
        : pw.ThemeData.withFont(
            base: fonts.sans,
            bold: fonts.sansBold,
            fontFallback: [fonts.naskh, fonts.naskhBold],
          ),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
      textDirection: dir,
      theme:
          pw.ThemeData.withFont(
            base: urdu ? fonts.naskh : fonts.sans,
            bold: urdu ? fonts.naskhBold : fonts.sansBold,
            fontFallback: urdu
                ? [fonts.sans, fonts.sansBold]
                : [fonts.naskh, fonts.naskhBold],
          ).copyWith(
            defaultTextStyle: pw.TextStyle(fontSize: 10, color: _Palette.text),
          ),
      header: (context) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 6),
        margin: const pw.EdgeInsets.only(bottom: 10),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            bottom: pw.BorderSide(color: _Palette.primary, width: 1.2),
          ),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            text(
              urdu ? AppStrings.appNameUrdu : AppStrings.appName,
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 13,
                color: _Palette.primary,
              ),
            ),
            text(
              tr('Generated on {date}', {'date': date(generatedOn)}),
              style: const pw.TextStyle(fontSize: 9, color: _Palette.muted),
            ),
          ],
        ),
      ),
      footer: (context) => pw.Column(
        children: [
          pw.Divider(color: _Palette.line, thickness: 0.5),
          text(
            '${tr(AppStrings.disclaimerTitle)}: ${tr(AppStrings.disclaimer)}',
            style: const pw.TextStyle(fontSize: 7.5, color: _Palette.muted),
          ),
          pw.SizedBox(height: 2),
          pw.Align(
            alignment: pw.Alignment.center,
            child: text(
              tr('Page {n} of {total}', {
                'n': context.pageNumber,
                'total': context.pagesCount,
              }),
              style: const pw.TextStyle(fontSize: 8, color: _Palette.muted),
            ),
          ),
        ],
      ),
      build: (context) => [
        text(
          tr('Growth report'),
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 20),
        ),
        pw.SizedBox(height: 8),
        childDetails(),
        heading(tr('Latest assessment')),
        latestResult(),
        heading(tr('AI screening support')),
        aiScreening(),
        heading(tr('Measurements')),
        visitTable(),
        pw.SizedBox(height: 4),
        text(
          tr(
            'HAZ height-for-age, WAZ weight-for-age, WHZ weight-for-height and BAZ BMI-for-age z-scores. '
            'A dash means the value could not be calculated.',
          ),
          style: const pw.TextStyle(fontSize: 8, color: _Palette.muted),
        ),
        if (charts.isNotEmpty) ...[
          // The heading, key and first chart are one block, so the heading is
          // never left alone at the bottom of a page.
          unsplittable(
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                heading(tr('Growth charts')),
                text(
                  tr('Reference: {reference}', {
                    'reference': tr(latestAssessment.zScores.reference.label),
                  }),
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    color: _Palette.muted,
                  ),
                ),
                pw.SizedBox(height: 4),
                legend(),
                pw.SizedBox(height: 8),
                charts.first,
                pw.SizedBox(height: 10),
              ],
            ),
          ),
          for (final c in charts.skip(1)) ...[c, pw.SizedBox(height: 10)],
        ],
      ],
    ),
  );

  return doc.save();
}
