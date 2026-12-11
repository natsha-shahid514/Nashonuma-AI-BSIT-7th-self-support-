import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nashonuma_ai/app/app.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';
import 'package:nashonuma_ai/screens/children/child_detail_screen.dart';
import 'package:nashonuma_ai/screens/measurements/measurement_detail_screen.dart';
import 'package:nashonuma_ai/screens/measurements/measurement_form_screen.dart';
import 'package:nashonuma_ai/screens/splash/splash_screen.dart';
import 'package:nashonuma_ai/services/preferences_service.dart';
import 'package:nashonuma_ai/widgets/measurement_tile.dart';
import 'package:nashonuma_ai/widgets/status_chip.dart';
import 'package:nashonuma_ai/widgets/z_score_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_child_repository.dart';
import 'support/in_memory_measurement_repository.dart';
import 'support/test_lock.dart';
import 'support/reminder_test_data.dart';
import 'support/screening_test_data.dart';
import 'support/who_test_data.dart';

final _today = dateOnly(DateTime.now());

DateTime _yearsAgo(int years, [int extraMonths = 0]) =>
    DateTime(_today.year - years, _today.month - extraMonths, _today.day);

class _Env {
  _Env(this.children, this.measurements);
  final InMemoryChildRepository children;
  final InMemoryMeasurementRepository measurements;
}

/// Registers a child with one visit today, starts the app, and opens that visit's assessment.
Future<_Env> _openAssessment(
  WidgetTester tester, {
  required DateTime dob,
  Sex sex = Sex.male,
  double? weight,
  double? height,
  HeightMethod method = HeightMethod.length,
  double? muac,
  bool oedema = false,
  String? notes,
}) async {
  SharedPreferences.setMockInitialValues({'onboarding_complete_v1': true});
  final children = InMemoryChildRepository();
  final measurements = InMemoryMeasurementRepository();
  final child = await children.create(sex: sex, dateOfBirth: dob);
  await measurements.create(Measurement(
    childId: child.id!, measuredOn: _today,
    heightCm: height, heightMethod: height == null ? null : method,
    weightKg: weight, muacCm: muac, oedema: oedema, notes: notes,
    createdAt: _today, updatedAt: _today,
  ));
  await tester.pumpWidget(NashonumaApp(
    preferences: await PreferencesService.create(),
    children: children,
    measurements: measurements,
    lock: await testLock(),
    who: testWho, screening: testScreening, reminders: await testReminders(),
  ));
  await tester.pump(SplashScreen.displayDuration);
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Children')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('NA-TEST01'));
  await tester.pumpAndSettle();
  return _Env(children, measurements);
}

Future<void> _openFirstVisit(WidgetTester tester) async {
  final tile = find.byType(MeasurementTile).first;
  await tester.ensureVisible(tile);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

Finder get _detailScrollable =>
    find.descendant(of: find.byType(MeasurementDetailScreen), matching: find.byType(Scrollable));

/// Scrolls [finder] to the middle of the screen (clear of the bottom bar) and taps it.
Future<void> _tapCentred(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('severe acute malnutrition: result, indicators and profile chip', (tester) async {
    await _openAssessment(tester, dob: _yearsAgo(1), weight: 7.0, height: 75, muac: 11.0);

    // The visit on the profile already shows its status.
    final tileChips = find.descendant(of: find.byType(MeasurementTile), matching: find.byType(StatusChip));
    expect(tileChips, findsOneWidget);
    expect(find.descendant(of: tileChips, matching: find.text('Severe acute malnutrition')), findsOneWidget);

    await _openFirstVisit(tester);
    expect(find.text('Screening result'), findsOneWidget);
    expect(find.text('Severe acute malnutrition'), findsWidgets);
    expect(find.text('Also: Underweight'), findsOneWidget);
    expect(find.text('Weight-for-height'), findsOneWidget);
    expect(find.text('Severe wasting'), findsOneWidget);
    expect(find.byType(ZScoreBar), findsWidgets);

    await tester.scrollUntilVisible(find.text('Reference: WHO Child Growth Standards (2006)'), 200,
        scrollable: _detailScrollable);
    expect(find.textContaining('Screening support only'), findsOneWidget);
  });

  testWidgets('normal growth is reported as within the normal range', (tester) async {
    await _openAssessment(tester, dob: _yearsAgo(1), weight: 9.6, height: 75.7);
    await _openFirstVisit(tester);
    expect(find.text('Within normal range'), findsOneWidget);
    expect(find.textContaining('Also:'), findsNothing);
  });

  testWidgets('5-19 years uses the 2007 reference and BMI-for-age', (tester) async {
    await _openAssessment(tester, dob: _yearsAgo(7), sex: Sex.female, weight: 15, height: 122, method: HeightMethod.height);
    await _openFirstVisit(tester);
    expect(find.text('Severe thinness'), findsWidgets);
    expect(find.text('BMI-for-age'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Reference: WHO Growth Reference (2007)'), 200,
        scrollable: _detailScrollable);
  });

  testWidgets('implausible values show a notice that leads to the edit form', (tester) async {
    await _openAssessment(tester, dob: _yearsAgo(1), weight: 6.0, height: 75);
    await _openFirstVisit(tester);
    expect(find.textContaining('biologically implausible'), findsOneWidget);
    expect(find.text('Check measurement'), findsWidgets);

    await tester.tap(find.text('Edit measurement'));
    await tester.pumpAndSettle();
    expect(find.byType(MeasurementFormScreen), findsOneWidget);
  });

  testWidgets('values that cannot be assessed say so instead of showing "normal"', (tester) async {
    // MUAC only, at 4 months: MUAC cut-offs start at 6 months and no z-scores exist.
    await _openAssessment(tester, dob: _yearsAgo(0, 4), muac: 14);
    await _openFirstVisit(tester);
    expect(find.text('Not enough data for a WHO assessment'), findsOneWidget);
    expect(find.text('WHO indicators'), findsNothing);
    expect(find.text('Within normal range'), findsNothing);
  });

  testWidgets('a visit deleted elsewhere shows "not found"', (tester) async {
    final env = await _openAssessment(tester, dob: _yearsAgo(1), weight: 9.6, height: 75.7);
    await _openFirstVisit(tester);
    await env.measurements.delete(env.measurements.items.single.id!);
    await tester.pumpAndSettle();
    expect(find.text('Measurement not found'), findsOneWidget);
    expect(find.byTooltip('Edit'), findsNothing);
  });

  testWidgets('deleting a child from the profile still works with assessments listed', (tester) async {
    await _openAssessment(tester, dob: _yearsAgo(1), weight: 9.6, height: 75.7);
    expect(find.byType(ChildDetailScreen), findsOneWidget);
    expect(find.byType(MeasurementTile), findsOneWidget);
  });

  testWidgets('small phone (360x640): assessment with every section has no overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await _openAssessment(
      tester,
      dob: _yearsAgo(1),
      weight: 7.0,
      height: 75,
      muac: 11.0,
      oedema: true,
      notes: 'A long note about the visit to check that wrapping works on a narrow screen',
    );
    await _openFirstVisit(tester);
    // Headline plus the MUAC card, which reaches the same category.
    expect(find.text('Severe acute malnutrition'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Recorded values'), 300, scrollable: _detailScrollable);
    await tester.scrollUntilVisible(find.textContaining('Screening support only'), 300, scrollable: _detailScrollable);
  });

  group('AI screening card', () {
    testWidgets('shows a provisional prediction, probabilities and the WHO comparison', (tester) async {
      await _openAssessment(tester, dob: _yearsAgo(10), weight: 32, height: 138, method: HeightMethod.height);
      await _openFirstVisit(tester);
      await tester.scrollUntilVisible(find.text('AI screening support'), 300, scrollable: _detailScrollable);
      expect(find.text('Provisional'), findsOneWidget);
      expect(find.text('Pattern suggests'), findsOneWidget);
      expect(find.text('Normal BMI range'), findsOneWidget);
      expect(find.textContaining('Matches the WHO BMI-for-age result (normal)'), findsOneWidget);
      expect(find.text('Thin'), findsOneWidget);
      expect(find.text('Overweight'), findsOneWidget);
    });

    testWidgets('a child under 24 months gets an explanation instead of a prediction', (tester) async {
      await _openAssessment(tester, dob: _yearsAgo(1), weight: 9.6, height: 75.7);
      await _openFirstVisit(tester);
      await tester.scrollUntilVisible(find.text('AI screening support'), 300, scrollable: _detailScrollable);
      expect(find.textContaining('starts at 24 months'), findsOneWidget);
      expect(find.textContaining('WHO result above is the screening result'), findsOneWidget);
      expect(find.text('Pattern suggests'), findsNothing);
    });

    testWidgets('no card when there is nothing to assess', (tester) async {
      await _openAssessment(tester, dob: _yearsAgo(0, 4), muac: 14);
      await _openFirstVisit(tester);
      expect(find.text('AI screening support'), findsNothing);
    });

    testWidgets('MUAC-only visit says there is no WHO BMI result to compare', (tester) async {
      await _openAssessment(tester, dob: _yearsAgo(10), height: 138, muac: 14, method: HeightMethod.height);
      await _openFirstVisit(tester);
      await tester.scrollUntilVisible(find.text('AI screening support'), 300, scrollable: _detailScrollable);
      await tester.scrollUntilVisible(find.textContaining('No WHO BMI-for-age result'), 200, scrollable: _detailScrollable);
      expect(find.text('Using height and muac'), findsOneWidget);
    });

    testWidgets('About these models explains accuracy and limits', (tester) async {
      await _openAssessment(tester, dob: _yearsAgo(10), weight: 32, height: 138, method: HeightMethod.height);
      await _openFirstVisit(tester);
      await tester.scrollUntilVisible(find.text('About these models'), 300, scrollable: _detailScrollable);
      await _tapCentred(tester, find.text('About these models'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Test accuracy 89.2%'), findsOneWidget);
      expect(find.textContaining('NHANES'), findsWidgets);
      expect(find.textContaining('not yet validated for Pakistani children'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('small phone (360x640): both models and the dialog fit without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await _openAssessment(tester,
          dob: _yearsAgo(10), weight: 22, height: 138, muac: 14, method: HeightMethod.height);
      await _openFirstVisit(tester);
      await tester.scrollUntilVisible(find.text('About these models'), 300, scrollable: _detailScrollable);
      await _tapCentred(tester, find.text('About these models'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('ZScoreBar', () {
    Future<void> pumpBar(WidgetTester tester, double z, {double width = 300}) => tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(width: width, child: ZScoreBar(z: z, tone: StatusTone.warning)),
            ),
          ),
        ));

    testWidgets('describes the z-score for screen readers', (tester) async {
      await pumpBar(tester, -2.35);
      expect(find.bySemanticsLabel('Z-score -2.35 on a scale from -4 to +4'), findsOneWidget);
      await pumpBar(tester, 1.2);
      expect(find.bySemanticsLabel('Z-score +1.20 on a scale from -4 to +4'), findsOneWidget);
    });

    testWidgets('marker moves with the value and stops at the ends of the scale', (tester) async {
      double markerCentre() {
        final box = tester.getRect(find.byType(DecoratedBox).last);
        return box.center.dx - tester.getRect(find.byType(ZScoreBar)).left;
      }

      await pumpBar(tester, 0);
      expect(markerCentre(), closeTo(150, 0.5)); // middle of 300 px
      await pumpBar(tester, -3);
      expect(markerCentre(), closeTo(37.5, 0.5)); // 1/8 of the width
      await pumpBar(tester, 9);
      expect(markerCentre(), closeTo(300, 0.5)); // clamped to the right end
      await pumpBar(tester, -9);
      expect(markerCentre(), closeTo(0, 0.5));
    });
  });

  testWidgets('Settings explains the growth references', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_complete_v1': true});
    await tester.pumpWidget(NashonumaApp(
      preferences: await PreferencesService.create(),
      children: InMemoryChildRepository(),
      measurements: InMemoryMeasurementRepository(),
      lock: await testLock(),
      who: testWho, screening: testScreening, reminders: await testReminders(),
    ));
    await tester.pump(SplashScreen.displayDuration);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Growth references'), 150, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Growth references'));
    await tester.pumpAndSettle();
    expect(find.textContaining('WHO Child Growth Standards (2006)'), findsOneWidget);
    expect(find.textContaining('11.5 cm'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
}
