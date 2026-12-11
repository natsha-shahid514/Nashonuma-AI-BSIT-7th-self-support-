import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../core/ml/screening_service.dart';
import '../../core/who/nutrition_status.dart';
import '../../core/who/who_calculator.dart';
import '../../models/child.dart';
import '../../models/measurement.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/age.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/child_tile.dart';
import '../../widgets/disclaimer_banner.dart';
import '../../widgets/live_query.dart';
import '../../widgets/section_header.dart';
import '../../widgets/severity_style.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/z_score_bar.dart';
import 'ai_screening_card.dart';
import 'measurement_form_screen.dart';
import '../../l10n/format.dart';
import '../../l10n/translate.dart';

/// Which visit to show.
class MeasurementDetailArgs {
  const MeasurementDetailArgs({required this.child, required this.measurementId});

  final Child child;
  final int measurementId;
}

/// The WHO assessment of one visit: overall status, z-scores per indicator
/// and the values that were recorded.
class MeasurementDetailScreen extends StatelessWidget {
  const MeasurementDetailScreen({super.key, required this.args});

  final MeasurementDetailArgs args;

  Child get child => args.child;

  Future<void> _edit(BuildContext context, Measurement m) async {
    final result = await Navigator.of(context).pushNamed<MeasurementFormResult>(
      AppRoutes.measurementForm,
      arguments: MeasurementFormArgs(child: child, existing: m),
    );
    // The visit no longer exists: leave its (now empty) result page too.
    if (result == MeasurementFormResult.deleted && context.mounted) Navigator.of(context).pop();
  }

  Widget _bodyFor(BuildContext context, Measurement m) {
    final scope = AppScope.of(context);
    final assessment = scope.who.assessVisit(child, m);
    return _AssessmentBody(
      child: child,
      measurement: m,
      assessment: assessment,
      screening: scope.screening.screen(child, m, assessment),
      onEdit: () => _edit(context, m),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return LiveQuery<Measurement?>(
      listenables: [scope.measurements],
      load: () async {
        final all = await scope.measurements.forChild(child.id!);
        for (final m in all) {
          if (m.id == args.measurementId) return m;
        }
        return null;
      },
      builder: (context, snapshot) {
        final m = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(context.tr('Growth assessment')),
            actions: [
              if (m != null)
                IconButton(
                  tooltip: context.tr('Edit'),
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _edit(context, m),
                ),
            ],
          ),
          body: switch (snapshot) {
            AsyncSnapshot(hasError: true) => ErrorView(message: context.tr('This assessment could not be loaded.')),
            AsyncSnapshot(connectionState: ConnectionState.waiting) => const LoadingView(),
            _ when m == null => EmptyStateView(
              icon: Icons.event_busy_outlined,
              title: context.tr('Measurement not found'),
              message: context.tr('This visit may have been deleted.'),
            ),
            _ => _bodyFor(context, m),
          },
        );
      },
    );
  }
}

class _AssessmentBody extends StatelessWidget {
  const _AssessmentBody({
    required this.child,
    required this.measurement,
    required this.assessment,
    required this.screening,
    required this.onEdit,
  });

  final Child child;
  final Measurement measurement;
  final NutritionAssessment assessment;
  final ScreeningResult screening;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final m = measurement;
    final age = Age.between(child.dateOfBirth, m.measuredOn);
    final date = formatDate(context, m.measuredOn);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xxl),
      children: [
        Row(
          children: [
            ChildAvatar(sex: child.sex, size: 40),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(child.code, style: text.titleSmall?.copyWith(letterSpacing: 0.6)),
                  Text(context.tr('{date} · age {age}', {'date': date, 'age': ageLabel(context, age)}), style: text.bodySmall),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _StatusCard(assessment: assessment),
        if (assessment.hasImplausible) ...[
          const SizedBox(height: AppSpacing.md),
          _ImplausibleNotice(onEdit: onEdit),
        ],
        if (assessment.hasResults) ...[
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(
            title: context.tr('WHO indicators'),
            subtitle: context.tr('Z-scores compare the child with the WHO reference'),
          ),
          for (final r in assessment.indicators) ...[
            _IndicatorCard(result: r),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
        if (assessment.hasResults) ...[
          const SizedBox(height: AppSpacing.md),
          AiScreeningCard(result: screening),
        ],
        const SizedBox(height: AppSpacing.md),
        _ValuesCard(measurement: m, assessment: assessment),
        const SizedBox(height: AppSpacing.md),
        Text(context.tr('Reference: {label}', {'label': context.tr(assessment.zScores.reference.label)}),
          textAlign: TextAlign.center,
          style: text.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        const DisclaimerBanner(compact: true),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.assessment});

  final NutritionAssessment assessment;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tone = assessment.tone;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tone.foreground.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(assessment.icon, color: tone.foreground, size: 32),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('Screening result'), style: text.bodySmall?.copyWith(color: tone.foreground)),
                const SizedBox(height: AppSpacing.xxs),
                Text(context.tr(assessment.headline), style: text.titleLarge?.copyWith(color: AppColors.textPrimary)),
                if (assessment.otherConcerns.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    context.tr('Also: {concerns}', {'concerns': assessment.otherConcerns.map(context.tr).join(context.tr(', '))}),
                    style: text.bodyMedium,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImplausibleNotice extends StatelessWidget {
  const _ImplausibleNotice({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      color: AppColors.warningLight,
      borderColor: AppColors.warning.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.fact_check_outlined, color: AppColors.warning),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(context.tr('Some z-scores are biologically implausible, which usually means a measurement or date was entered wrongly. Please re-measure and correct this visit.'),
                  style: text.bodyMedium?.copyWith(color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: context.tr('Edit measurement'),
            icon: Icons.edit_outlined,
            variant: AppButtonVariant.outline,
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}

class _IndicatorCard extends StatelessWidget {
  const _IndicatorCard({required this.result});

  final IndicatorResult result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tone = result.implausible ? StatusTone.warning : result.severity.tone;
    final z = result.z;
    final isMuac = result.indicator == GrowthIndicator.muac;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr(result.indicator.label), style: text.titleSmall),
                    Text(context.tr(result.indicator.detects), style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: StatusChip(label: context.tr(result.category), tone: tone),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (isMuac)
            Text(
              '${formatMeasure(result.valueCm!)} cm'
              '${z == null ? '' : '   ·   ${context.tr('MUAC-for-age z = {z}', {'z': formatZ(z)})}'}',
              style: text.titleMedium,
            )
          else if (z != null)
            Text('z = ${formatZ(z)}', style: text.titleMedium),
          if (z != null) ...[const SizedBox(height: AppSpacing.xs), ZScoreBar(z: z, tone: tone)],
        ],
      ),
    );
  }
}

class _ValuesCard extends StatelessWidget {
  const _ValuesCard({required this.measurement, required this.assessment});

  final Measurement measurement;
  final NutritionAssessment assessment;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final m = measurement;
    final adjusted = assessment.zScores.lengthHeightCm;
    final rows = <(String, String)>[
      if (m.heightCm != null)
        (
          m.heightMethod == HeightMethod.length
              ? context.tr('Length (lying down)')
              : context.tr('Height (standing)'),
          '${formatMeasure(m.heightCm!)} cm'
              '${adjusted != null && (adjusted - m.heightCm!).abs() > 1e-9 ? ' (${context.tr('{value} cm after WHO adjustment', {'value': formatMeasure(adjusted)})})' : ''}',
        ),
      if (m.weightKg != null) (context.tr('Weight'), '${formatMeasure(m.weightKg!, decimals: 2)} kg'),
      if (m.muacCm != null) (context.tr('MUAC'), '${formatMeasure(m.muacCm!)} cm'),
      if (m.bmi != null) (context.tr('BMI'), '${formatMeasure(m.bmi!)} kg/m²'),
      (context.tr('Bilateral oedema'), m.oedema ? context.tr('Present') : context.tr('Not present')),
      if (m.notes != null) (context.tr('Notes'), m.notes!),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('Recorded values'), style: text.titleSmall),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 120, child: Text(label, style: text.bodySmall)),
                  Expanded(
                    child: Text(value, style: text.bodyMedium?.copyWith(color: AppColors.textPrimary)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
