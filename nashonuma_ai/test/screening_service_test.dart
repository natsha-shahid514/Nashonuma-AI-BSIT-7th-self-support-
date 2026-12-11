import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/core/ml/screening_service.dart';
import 'package:nashonuma_ai/models/child.dart';
import 'package:nashonuma_ai/models/measurement.dart';

import 'support/screening_test_data.dart';
import 'support/who_test_data.dart';

final _today = DateTime(2026, 6, 15);

Child _child({required int years, int months = 0, Sex sex = Sex.male}) => Child(
      id: 1,
      code: 'NA-TEST01',
      sex: sex,
      dateOfBirth: DateTime(_today.year - years, _today.month - months, _today.day),
      createdAt: _today,
      updatedAt: _today,
    );

Measurement _visit({double? height, double? weight, double? muac, bool oedema = false}) => Measurement(
      childId: 1,
      measuredOn: _today,
      heightCm: height,
      heightMethod: height == null ? null : HeightMethod.height,
      weightKg: weight,
      muacCm: muac,
      oedema: oedema,
      createdAt: _today,
      updatedAt: _today,
    );

ScreeningResult _screen(Child c, Measurement m) =>
    testScreening.screen(c, m, testWho.assessVisit(c, m));

void main() {
  group('WHO BMI-for-age category', () {
    test('thin below -2', () => expect(whoBmiStatus(-2.01, 100), BmiStatus.thin));
    test('-2 itself is normal', () => expect(whoBmiStatus(-2, 100), BmiStatus.normal));
    test('under 5: overweight above +2 only', () {
      expect(whoBmiStatus(1.5, 40), BmiStatus.normal);
      expect(whoBmiStatus(2.01, 40), BmiStatus.overweight);
    });
    test('from 5: overweight above +1', () {
      expect(whoBmiStatus(1.0, 60), BmiStatus.normal);
      expect(whoBmiStatus(1.01, 60), BmiStatus.overweight);
    });
    test('no z-score gives no category', () => expect(whoBmiStatus(null, 100), isNull));
  });

  group('eligibility', () {
    test('under 24 months is too young', () {
      final r = _screen(_child(years: 1), _visit(height: 80, weight: 10));
      expect(r.unavailable, ScreeningUnavailable.tooYoung);
      expect(r.predictions, isEmpty);
    });

    test('19 years or older is too old', () {
      final r = _screen(_child(years: 19, months: 2), _visit(height: 170, weight: 60));
      expect(r.unavailable, ScreeningUnavailable.tooOld);
    });

    test('oedema switches screening off', () {
      final r = _screen(_child(years: 4), _visit(height: 100, weight: 14, oedema: true));
      expect(r.unavailable, ScreeningUnavailable.oedema);
    });

    test('implausible measurements switch screening off', () {
      final r = _screen(_child(years: 4), _visit(height: 100, weight: 40));
      expect(r.unavailable, ScreeningUnavailable.implausible);
    });

    test('needs height plus weight or MUAC', () {
      expect(_screen(_child(years: 4), _visit(weight: 14)).unavailable, ScreeningUnavailable.missingInputs);
      expect(_screen(_child(years: 4), _visit(height: 100)).unavailable, ScreeningUnavailable.missingInputs);
    });
  });

  group('predictions', () {
    test('height and weight gives the full model only', () {
      final r = _screen(_child(years: 8), _visit(height: 128, weight: 26));
      expect(r.isAvailable, isTrue);
      expect(r.predictions.map((p) => p.variant), [ScreeningVariant.full]);
    });

    test('height and MUAC gives the MUAC model only', () {
      final r = _screen(_child(years: 8), _visit(height: 128, muac: 18));
      expect(r.predictions.map((p) => p.variant), [ScreeningVariant.muac]);
      expect(r.predictions.single.whoStatus, isNull);
      expect(r.predictions.single.whoAgreement, WhoAgreement.notComparable);
    });

    test('all three measurements give both models', () {
      final r = _screen(_child(years: 8), _visit(height: 128, weight: 26, muac: 18));
      expect(r.predictions.map((p) => p.variant), [ScreeningVariant.full, ScreeningVariant.muac]);
    });

    test('probabilities sum to 1 and the top class is the prediction', () {
      final p = _screen(_child(years: 8), _visit(height: 128, weight: 26)).predictions.single;
      expect(p.probabilities.values.reduce((a, b) => a + b), closeTo(1, 1e-9));
      expect(p.confidence, p.probabilities[p.predicted]);
    });

    test('a very thin child: WHO says thin, and any model miss is shown as a difference', () {
      // The thin class is the models' weak spot (few thin children in the
      // training data), so the model may call this child normal. The WHO
      // category must still be thin and a miss must surface as "differs".
      final p = _screen(_child(years: 10), _visit(height: 138, weight: 22)).predictions.single;
      expect(p.whoStatus, BmiStatus.thin);
      expect(p.whoAgreement, p.predicted == BmiStatus.thin ? WhoAgreement.agrees : WhoAgreement.differs);
    });

    test('a very small MUAC is predicted thin by the MUAC model', () {
      final p = _screen(_child(years: 10), _visit(height: 138, muac: 14)).predictions.single;
      expect(p.variant, ScreeningVariant.muac);
      expect(p.predicted, BmiStatus.thin);
    });

    test('a clearly overweight child is flagged overweight', () {
      final p = _screen(_child(years: 10), _visit(height: 138, weight: 55)).predictions.single;
      expect(p.whoStatus, BmiStatus.overweight);
      expect(p.predicted, BmiStatus.overweight);
    });

    test('a normal child is normal with high confidence', () {
      final p = _screen(_child(years: 10), _visit(height: 138, weight: 32)).predictions.single;
      expect(p.whoStatus, BmiStatus.normal);
      expect(p.predicted, BmiStatus.normal);
      expect(p.lowConfidence, isFalse);
    });
  });

  group('agreement and confidence', () {
    ModelPrediction make(Map<BmiStatus, double> probs, BmiStatus? who) => ModelPrediction(
          variant: ScreeningVariant.full,
          info: testScreening.full.info,
          probabilities: probs,
          whoStatus: who,
        );

    test('a mismatch is reported as differs', () {
      final p = make({BmiStatus.normal: 0.8, BmiStatus.overweight: 0.1, BmiStatus.thin: 0.1}, BmiStatus.thin);
      expect(p.whoAgreement, WhoAgreement.differs);
    });

    test('top probability below 60% is low confidence', () {
      final p = make({BmiStatus.normal: 0.55, BmiStatus.overweight: 0.05, BmiStatus.thin: 0.4}, BmiStatus.normal);
      expect(p.lowConfidence, isTrue);
      expect(make({BmiStatus.normal: 0.6, BmiStatus.overweight: 0.2, BmiStatus.thin: 0.2}, null).lowConfidence, isFalse);
    });
  });
}
