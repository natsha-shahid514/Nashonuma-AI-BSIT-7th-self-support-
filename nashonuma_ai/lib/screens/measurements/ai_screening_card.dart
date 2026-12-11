import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/ml/screening_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/status_chip.dart';
import '../../l10n/translate.dart';

extension on BmiStatus {
  StatusTone get tone =>
      this == BmiStatus.normal ? StatusTone.success : StatusTone.warning;
}

/// The second-opinion card on the assessment screen: what the on-device
/// models suggest, how sure they are and whether the WHO result agrees.
///
/// Always labelled provisional; the WHO assessment above it stays the result
/// to act on.
class AiScreeningCard extends StatelessWidget {
  const AiScreeningCard({super.key, required this.result});

  final ScreeningResult result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_outlined,
                color: AppColors.secondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  context.tr('AI screening support'),
                  style: text.titleSmall,
                ),
              ),
              StatusChip(
                label: context.tr('Provisional'),
                tone: StatusTone.info,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (result.unavailable case final reason?)
            Text(context.tr(reason.message), style: text.bodyMedium)
          else
            for (final p in result.predictions) ...[
              _PredictionView(prediction: p),
              const SizedBox(height: AppSpacing.md),
            ],
          Text(
            context.tr(
              'A second opinion from a small model trained on U.S. survey data. It supports, but never replaces, the WHO result above.',
            ),
            style: text.bodySmall,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => showAboutModelsDialog(context),
              child: Text(context.tr('About these models')),
            ),
          ),
        ],
      ),
    );
  }
}

class _PredictionView extends StatelessWidget {
  const _PredictionView({required this.prediction});

  final ModelPrediction prediction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = prediction;
    final who = p.whoStatus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('Using {inputs}', {
            'inputs': context.isUrdu
                ? context.tr(p.variant.inputs)
                : p.variant.inputs.toLowerCase(),
          }),
          style: text.bodySmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(context.tr('Pattern suggests'), style: text.bodyMedium),
            StatusChip(
              label: context.tr(p.predicted.phrase),
              tone: p.predicted.tone,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final s in BmiStatus.values)
          _ProbabilityRow(
            status: s,
            value: p.probabilities[s] ?? 0,
            highlighted: s == p.predicted,
          ),
        if (p.lowConfidence) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.tr(
              'Low confidence: the model is not clearly favouring one category.',
            ),
            style: text.bodySmall?.copyWith(color: AppColors.warning),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(
          switch (p.whoAgreement) {
            WhoAgreement.agrees => context.tr(
              'Matches the WHO BMI-for-age result ({status}).',
              {'status': context.tr(who!.label).toLowerCase()},
            ),
            WhoAgreement.differs => context.tr(
              'Differs from the WHO BMI-for-age result ({status}). Follow the WHO result and re-check the measurements.',
              {'status': context.tr(who!.label).toLowerCase()},
            ),
            WhoAgreement.notComparable => context.tr(
              'No WHO BMI-for-age result to compare with for this visit.',
            ),
          },
          style: text.bodyMedium?.copyWith(
            color: p.whoAgreement == WhoAgreement.differs
                ? AppColors.warning
                : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ProbabilityRow extends StatelessWidget {
  const _ProbabilityRow({
    required this.status,
    required this.value,
    required this.highlighted,
  });

  final BmiStatus status;
  final double value;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final percent = (value * 100).round();
    return Semantics(
      label: context.tr('{status} {percent} percent', {
        'status': context.tr(status.label),
        'percent': percent,
      }),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(
              width: 84,
              child: Text(
                context.tr(status.label),
                style: text.bodySmall?.copyWith(
                  color: highlighted
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontWeight: highlighted ? FontWeight.w600 : null,
                ),
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value.clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: AppColors.surfaceMuted,
                  color: highlighted
                      ? status.tone.foreground
                      : AppColors.textMuted,
                ),
              ),
            ),
            SizedBox(
              width: 44,
              child: Text(
                '$percent%',
                textAlign: TextAlign.end,
                style: text.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Explains where the models came from and how well they did in testing.
Future<void> showAboutModelsDialog(BuildContext context) {
  final screening = AppScope.of(context).screening;
  final text = Theme.of(context).textTheme;
  final models = [
    for (final v in ScreeningVariant.values) (v, screening.modelFor(v).info),
  ];
  String pct(double x) => '${(x * 100).toStringAsFixed(1)}%';
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.tr('About these models')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr(
                'Both models are random forests that run on this phone. They learn to place a child in the thin, normal or overweight BMI-for-age category from age, sex and body measurements.',
              ),
              style: text.bodyMedium,
            ),
            for (final (v, info) in models) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(context.tr(v.inputs), style: text.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.tr(
                  'Trained on {records} {source} records ({date}).\nTest accuracy {accuracy}, macro F1 {f1}.\nAges {min} to {max} months.',
                  {
                    'records': info.trainingRecords,
                    'source': info.trainedOn.toUpperCase(),
                    'date': info.trainedDate,
                    'accuracy': pct(info.testAccuracy),
                    'f1': pct(info.testMacroF1),
                    'min': info.minAgeMonths.round(),
                    'max': info.maxAgeMonths.round(),
                  },
                ),
                style: text.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text(context.tr('Label used'), style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.tr(models.first.$2.labelDefinition),
              style: text.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(context.tr('Limits'), style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.tr(
                '• Provisional: trained on NHANES (U.S.) data, not yet validated for Pakistani children.\n• Thinness is the least reliable category because very few thin children were in the test data.\n• Height-and-weight results mirror a WHO calculation; the WHO result is the one to act on.\n• Screening support only, not a diagnosis.',
              ),
              style: text.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('Close')),
        ),
      ],
    ),
  );
}
