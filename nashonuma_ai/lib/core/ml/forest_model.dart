import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show AssetBundle;

/// What the training script recorded about a model (`meta` in the JSON file).
class ModelInfo {
  const ModelInfo({
    required this.variant,
    required this.trainedOn,
    required this.trainedDate,
    required this.trainingRecords,
    required this.testAccuracy,
    required this.testMacroF1,
    required this.labelDefinition,
    required this.minAgeMonths,
    required this.maxAgeMonths,
    required this.provisional,
  });

  factory ModelInfo.fromJson(Map<String, dynamic> j) {
    final range = (j['age_range_months'] as List).cast<num>();
    return ModelInfo(
      variant: j['variant'] as String,
      trainedOn: j['trained_on'] as String,
      trainedDate: j['trained_date'] as String,
      trainingRecords: j['n_train'] as int,
      testAccuracy: (j['test_accuracy'] as num).toDouble(),
      testMacroF1: (j['test_macro_f1'] as num).toDouble(),
      labelDefinition: j['label_definition'] as String,
      minAgeMonths: range[0].toDouble(),
      maxAgeMonths: range[1].toDouble(),
      provisional: j['provisional'] as bool? ?? false,
    );
  }

  final String variant;

  /// Name of the training dataset, e.g. `nhanes`.
  final String trainedOn;
  final String trainedDate;
  final int trainingRecords;

  /// Results on the held-out test set, used once by the training script.
  final double testAccuracy;
  final double testMacroF1;
  final String labelDefinition;

  /// Ages the model was trained on: [minAgeMonths, maxAgeMonths).
  final double minAgeMonths;
  final double maxAgeMonths;

  /// Trained on stand-in data; to be replaced before any real-world use.
  final bool provisional;
}

class _Tree {
  _Tree(this.feature, this.threshold, this.left, this.right, this.value);

  factory _Tree.fromJson(Map<String, dynamic> j) => _Tree(
        (j['feature'] as List).cast<int>(),
        [for (final t in j['threshold'] as List) (t as num).toDouble()],
        (j['left'] as List).cast<int>(),
        (j['right'] as List).cast<int>(),
        [
          for (final row in j['value'] as List) [for (final p in row as List) (p as num).toDouble()],
        ],
      );

  final List<int> feature;
  final List<double> threshold;
  final List<int> left;
  final List<int> right;
  final List<List<double>> value;

  /// Class probabilities at the leaf reached by [x].
  List<double> leaf(List<double> x) {
    var n = 0;
    while (left[n] != -1) {
      n = x[feature[n]] <= threshold[n] ? left[n] : right[n];
    }
    return value[n];
  }
}

/// A random forest exported by `ml/nashonuma_ml/train.py` and evaluated in
/// Dart, so screening works offline and no child data leaves the phone.
///
/// The prediction is the average of every tree's leaf probabilities, exactly
/// as scikit-learn's `predict_proba`.
class ForestModel {
  ForestModel._(this.classes, this.features, this.info, this._trees, this.testVectors);

  factory ForestModel.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    if (type != 'forest') throw FormatException('Unsupported model type: $type');
    return ForestModel._(
      (json['classes'] as List).cast<String>(),
      (json['features'] as List).cast<String>(),
      ModelInfo.fromJson(json['meta'] as Map<String, dynamic>),
      [for (final t in json['trees'] as List) _Tree.fromJson(t as Map<String, dynamic>)],
      [
        for (final v in (json['test_vectors'] as List? ?? const []))
          (
            input: [for (final x in (v as Map)['x'] as List) (x as num).toDouble()],
            proba: [for (final p in v['proba'] as List) (p as num).toDouble()],
          ),
      ],
    );
  }

  static Future<ForestModel> loadAsset(AssetBundle bundle, String path) async =>
      ForestModel.fromJson(jsonDecode(await bundle.loadString(path)) as Map<String, dynamic>);

  /// Class names, in the order [predictProba] returns probabilities.
  final List<String> classes;

  /// Input features, in the order [predictProba] expects them.
  final List<String> features;
  final ModelInfo info;
  final List<_Tree> _trees;

  /// Inputs and scikit-learn outputs recorded at export, for self-checks.
  final List<({List<double> input, List<double> proba})> testVectors;

  /// Probability of each of [classes] for the feature vector [x].
  List<double> predictProba(List<double> x) {
    if (x.length != features.length) {
      throw ArgumentError('Expected ${features.length} features (${features.join(', ')}), got ${x.length}');
    }
    // scikit-learn converts inputs to 32-bit floats before comparing them with
    // its 64-bit thresholds; do the same so borderline values go the same way.
    final f32 = Float32List.fromList(x);
    final input = [for (final v in f32) v];

    final sum = List<double>.filled(classes.length, 0);
    for (final tree in _trees) {
      final p = tree.leaf(input);
      for (var c = 0; c < sum.length; c++) {
        sum[c] += p[c];
      }
    }
    return [for (final s in sum) s / _trees.length];
  }
}
