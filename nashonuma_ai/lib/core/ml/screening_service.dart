import 'package:flutter/services.dart' show AssetBundle;

import '../../models/child.dart';
import '../../models/measurement.dart';
import '../who/nutrition_status.dart';
import 'forest_model.dart';

/// BMI-for-age screening category, as predicted by the models and as defined
/// by the WHO cut-offs they were trained to reproduce.
enum BmiStatus {
  thin('Thin', 'Possible thinness'),
  normal('Normal', 'Normal BMI range'),
  overweight('Overweight', 'Possible overweight');

  const BmiStatus(this.label, this.phrase);
  final String label;
  final String phrase;

  static BmiStatus? fromClassName(String name) {
    for (final s in values) {
      if (s.name == name) return s;
    }
    return null;
  }
}

/// WHO 3-class BMI-for-age label, the target the models were trained on
/// (port of `bmi_status_3class` in `ml/nashonuma_ml/who.py`).
///
/// thin: z < -2. Overweight: z > +2 under 60 months, z > +1 from 60 months.
BmiStatus? whoBmiStatus(double? bmiForAgeZ, double ageMonths) {
  if (bmiForAgeZ == null || bmiForAgeZ.isNaN) return null;
  if (bmiForAgeZ < -2) return BmiStatus.thin;
  if ((ageMonths < 60 && bmiForAgeZ > 2) || (ageMonths >= 60 && bmiForAgeZ > 1)) return BmiStatus.overweight;
  return BmiStatus.normal;
}

/// The two exported models, named by the measurements they use.
enum ScreeningVariant {
  /// Age, sex, height and weight.
  full('Height and weight', 'bmi_status_full.json'),

  /// Age, sex, height and MUAC: needs no weight.
  muac('Height and MUAC', 'bmi_status_muac.json');

  const ScreeningVariant(this.inputs, this.fileName);
  final String inputs;
  final String fileName;
}

/// Why screening could not be run for a visit.
enum ScreeningUnavailable {
  tooYoung('AI screening starts at 24 months of age because the models were trained on children from 2 years. '
      'For this age, the WHO result above is the screening result.'),
  tooOld('AI screening covers ages 2 to under 19 years.'),
  oedema('AI screening is not used when oedema is present.'),
  implausible('AI screening is not used while a measurement looks implausible. Please re-check it.'),
  missingInputs('AI screening needs height together with weight or MUAC.');

  const ScreeningUnavailable(this.message);
  final String message;
}

/// Whether a prediction matches the WHO calculation for the same visit.
enum WhoAgreement { agrees, differs, notComparable }

/// One model's output for one visit.
class ModelPrediction {
  const ModelPrediction({
    required this.variant,
    required this.info,
    required this.probabilities,
    required this.whoStatus,
  });

  final ScreeningVariant variant;
  final ModelInfo info;
  final Map<BmiStatus, double> probabilities;

  /// The WHO BMI-for-age category for this visit, when it can be calculated.
  final BmiStatus? whoStatus;

  /// Below this the model is not clearly favouring one category.
  static const lowConfidenceBelow = 0.6;

  BmiStatus get predicted =>
      probabilities.entries.reduce((a, b) => b.value > a.value ? b : a).key;

  double get confidence => probabilities[predicted]!;

  bool get lowConfidence => confidence < lowConfidenceBelow;

  WhoAgreement get whoAgreement => switch (whoStatus) {
        null => WhoAgreement.notComparable,
        final who when who == predicted => WhoAgreement.agrees,
        _ => WhoAgreement.differs,
      };
}

/// The AI screening result for one visit: predictions, or why there are none.
class ScreeningResult {
  const ScreeningResult.available(this.predictions) : unavailable = null;
  const ScreeningResult.unavailable(ScreeningUnavailable this.unavailable) : predictions = const [];

  final List<ModelPrediction> predictions;
  final ScreeningUnavailable? unavailable;

  bool get isAvailable => unavailable == null;
}

/// Runs the on-device screening models.
///
/// The WHO calculation is always the primary result. These models give a
/// second opinion from a different set of inputs, mainly for the MUAC model
/// which works without a weight. They are only used inside the age range
/// they were trained on, and never when oedema or an implausible measurement
/// would make the inputs misleading.
class ScreeningService {
  const ScreeningService({required this.full, required this.muac});

  /// Loads both models from the app's bundled assets.
  static Future<ScreeningService> loadFromAssets(AssetBundle bundle) async => ScreeningService(
        full: await ForestModel.loadAsset(bundle, '$assetDir/${ScreeningVariant.full.fileName}'),
        muac: await ForestModel.loadAsset(bundle, '$assetDir/${ScreeningVariant.muac.fileName}'),
      );

  static const assetDir = 'assets/models';

  final ForestModel full;
  final ForestModel muac;

  ForestModel modelFor(ScreeningVariant v) => v == ScreeningVariant.full ? full : muac;

  /// Screens [m] for [child]. [who] is the WHO assessment of the same visit.
  ScreeningResult screen(Child child, Measurement m, NutritionAssessment who) {
    final ageMonths = who.zScores.ageMonths;
    final minAge = full.info.minAgeMonths > muac.info.minAgeMonths ? full.info.minAgeMonths : muac.info.minAgeMonths;
    final maxAge = full.info.maxAgeMonths < muac.info.maxAgeMonths ? full.info.maxAgeMonths : muac.info.maxAgeMonths;
    if (ageMonths < minAge) return const ScreeningResult.unavailable(ScreeningUnavailable.tooYoung);
    if (ageMonths >= maxAge) return const ScreeningResult.unavailable(ScreeningUnavailable.tooOld);
    if (m.oedema) return const ScreeningResult.unavailable(ScreeningUnavailable.oedema);
    if (who.hasImplausible) return const ScreeningResult.unavailable(ScreeningUnavailable.implausible);

    // The models were trained on standing height, so use WHO's adjusted
    // value (lying length from 2 years has 0.7 cm taken off).
    final height = who.zScores.lengthHeightCm ?? m.heightCm;
    if (height == null) return const ScreeningResult.unavailable(ScreeningUnavailable.missingInputs);

    final sex = child.sex == Sex.male ? 1.0 : 2.0;
    final whoStatus = whoBmiStatus(who.zScores.bfa, ageMonths);
    final predictions = <ModelPrediction>[
      if (m.weightKg != null) _predict(ScreeningVariant.full, [ageMonths, sex, height, m.weightKg!], whoStatus),
      if (m.muacCm != null) _predict(ScreeningVariant.muac, [ageMonths, sex, height, m.muacCm!], whoStatus),
    ];
    if (predictions.isEmpty) return const ScreeningResult.unavailable(ScreeningUnavailable.missingInputs);
    return ScreeningResult.available(predictions);
  }

  ModelPrediction _predict(ScreeningVariant variant, List<double> x, BmiStatus? whoStatus) {
    final model = modelFor(variant);
    final p = model.predictProba(x);
    return ModelPrediction(
      variant: variant,
      info: model.info,
      probabilities: {
        for (var i = 0; i < model.classes.length; i++)
          ?BmiStatus.fromClassName(model.classes[i]): p[i],
      },
      whoStatus: whoStatus,
    );
  }
}
