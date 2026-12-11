import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/core/ml/forest_model.dart';
import 'package:nashonuma_ai/core/ml/screening_service.dart';

import 'support/screening_test_data.dart';

Map<String, dynamic> _tinyForest({double threshold = 0.1}) => {
      'type': 'forest',
      'algorithm': 'random_forest',
      'features': ['a'],
      'classes': ['normal', 'overweight', 'thin'],
      'trees': [
        {
          'feature': [0, -2, -2],
          'threshold': [threshold, -2.0, -2.0],
          'left': [1, -1, -1],
          'right': [2, -1, -1],
          'value': [
            [0.0, 0.0, 0.0],
            [1.0, 0.0, 0.0],
            [0.0, 0.0, 1.0],
          ],
        },
      ],
      'test_vectors': <dynamic>[],
      'meta': {
        'variant': 'tiny',
        'trained_on': 'nhanes',
        'trained_date': '2026-01-01',
        'n_train': 10,
        'test_accuracy': 0.9,
        'test_macro_f1': 0.8,
        'label_definition': 'x',
        'age_range_months': [24.0, 229.0],
        'provisional': true,
      },
    };

void main() {
  group('parity with the training script', () {
    for (final v in ScreeningVariant.values) {
      test('${v.name} model reproduces all embedded test vectors', () {
        final model = testScreening.modelFor(v);
        expect(model.testVectors, hasLength(50));
        for (final t in model.testVectors) {
          final got = model.predictProba(t.input);
          for (var i = 0; i < got.length; i++) {
            // The JSON stores probabilities rounded to 6 decimals.
            expect(got[i], closeTo(t.proba[i], 1e-5), reason: 'input ${t.input}');
          }
        }
      });
    }

    test('metadata is loaded', () {
      expect(testScreening.full.info.provisional, isTrue);
      expect(testScreening.full.info.minAgeMonths, 24);
      expect(testScreening.muac.classes, ['normal', 'overweight', 'thin']);
    });
  });

  group('tree evaluation', () {
    test('goes left when value <= threshold, right otherwise', () {
      final m = ForestModel.fromJson(_tinyForest(threshold: 2.0));
      expect(m.predictProba([2.0]), [1.0, 0.0, 0.0]);
      expect(m.predictProba([2.5]), [0.0, 0.0, 1.0]);
    });

    test('inputs are rounded to float32 first, as scikit-learn does', () {
      // 0.1 as float32 is 0.10000000149..., just above the double 0.1,
      // so a float32 comparison goes right while a double one goes left.
      final m = ForestModel.fromJson(_tinyForest(threshold: 0.1));
      expect(m.predictProba([0.1]), [0.0, 0.0, 1.0]);
    });

    test('probabilities average over trees and sum to 1', () {
      for (final v in ScreeningVariant.values) {
        final p = testScreening.modelFor(v).predictProba([120, 1, 140, 30]);
        expect(p.reduce((a, b) => a + b), closeTo(1, 1e-9));
      }
    });

    test('wrong number of inputs is rejected', () {
      expect(() => testScreening.full.predictProba([1, 2, 3]), throwsArgumentError);
    });

    test('a file that is not a forest is rejected', () {
      expect(() => ForestModel.fromJson({..._tinyForest(), 'type': 'linear'}), throwsFormatException);
    });
  });

  test('the bundled files are valid JSON with the expected feature order', () {
    for (final (v, features) in [
      (ScreeningVariant.full, ['age_months', 'sex', 'height_cm', 'weight_kg']),
      (ScreeningVariant.muac, ['age_months', 'sex', 'height_cm', 'muac_cm']),
    ]) {
      final json = jsonDecode(File('assets/models/${v.fileName}').readAsStringSync()) as Map<String, dynamic>;
      expect(json['features'], features);
    }
  });
}
