import 'package:material_ui/material_ui.dart';

import '../core/who/nutrition_status.dart';
import '../models/child.dart';
import '../models/measurement.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/age.dart';
import 'app_card.dart';
import 'severity_style.dart';
import 'status_chip.dart';
import '../l10n/format.dart';
import '../l10n/translate.dart';

/// One measurement visit: date, age at the visit and the values recorded.
class MeasurementTile extends StatelessWidget {
  const MeasurementTile({
    super.key,
    required this.measurement,
    required this.child,
    this.assessment,
    this.onTap,
  });

  final Measurement measurement;
  final Child child;

  /// The WHO result for this visit; shown as a status chip when given.
  final NutritionAssessment? assessment;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final m = measurement;
    final age = Age.between(child.dateOfBirth, m.measuredOn);
    final bmi = m.bmi;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(formatDate(context, m.measuredOn), style: text.titleSmall)),
              Text(context.tr('Age {age}', {'age': ageLabel(context, age)}), style: text.bodySmall),
              if (onTap != null) ...[
                const SizedBox(width: AppSpacing.xs),
                const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textMuted),
              ],
            ],
          ),
          if (assessment != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusChip(label: context.tr(assessment!.headline), tone: assessment!.tone),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (m.heightCm != null)
                _Value(
                  label: context.tr(m.heightMethod == HeightMethod.length ? 'Length' : 'Height'),
                  value: '${formatMeasure(m.heightCm!)} cm',
                ),
              if (m.weightKg != null)
                _Value(label: context.tr('Weight'), value: '${formatMeasure(m.weightKg!, decimals: 2)} kg'),
              if (m.muacCm != null) _Value(label: context.tr('MUAC'), value: '${formatMeasure(m.muacCm!)} cm'),
              if (bmi != null) _Value(label: context.tr('BMI'), value: formatMeasure(bmi)),
            ],
          ),
          if (m.oedema) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusChip(label: context.tr('Bilateral oedema'), tone: StatusTone.danger),
            ),
          ],
          if (m.notes != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(m.notes!, style: text.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodySmall),
          Text(value, style: text.titleSmall),
        ],
      ),
    );
  }
}
