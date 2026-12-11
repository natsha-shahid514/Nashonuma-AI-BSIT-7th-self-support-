import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../core/who/growth_chart_data.dart';
import '../../core/who/growth_curves.dart';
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
import '../../widgets/growth_chart.dart';
import '../../widgets/live_query.dart';
import '../../widgets/severity_style.dart';
import '../../widgets/state_views.dart';
import '../measurements/measurement_form_screen.dart';
import '../../l10n/format.dart';
import '../../l10n/translate.dart';

/// Growth charts for one child: height-, weight- and BMI-for-age plotted
/// against the WHO curves.
class GrowthChartsScreen extends StatelessWidget {
  const GrowthChartsScreen({super.key, required this.childId});

  final int childId;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return LiveQuery<({Child? child, List<Measurement> visits})>(
      listenables: [scope.children, scope.measurements],
      queryKey: childId,
      load: () async => (
        child: await scope.children.getById(childId),
        visits: await scope.measurements.forChild(childId),
      ),
      builder: (context, snapshot) {
        final data = snapshot.data;
        return Scaffold(
          appBar: AppBar(title: Text(context.tr('Growth charts'))),
          body: switch (snapshot) {
            AsyncSnapshot(hasError: true) => ErrorView(message: context.tr('The charts could not be loaded.')),
            AsyncSnapshot(connectionState: ConnectionState.waiting) => const LoadingView(),
            _ when data?.child == null => EmptyStateView(
                icon: Icons.person_off_outlined,
                title: context.tr('Profile not found'),
                message: context.tr('This child may have been deleted.'),
              ),
            _ => _ChartsBody(child: data!.child!, visits: data.visits),
          },
        );
      },
    );
  }
}

class _ChartsBody extends StatefulWidget {
  const _ChartsBody({required this.child, required this.visits});

  final Child child;
  final List<Measurement> visits;

  @override
  State<_ChartsBody> createState() => _ChartsBodyState();
}

class _ChartsBodyState extends State<_ChartsBody> {
  GrowthIndicator _indicator = GrowthIndicator.hfa;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final child = widget.child;
    final who = AppScope.of(context).who;
    final data = GrowthChartData.build(who, child, widget.visits, _indicator);
    final age = Age.between(child.dateOfBirth, DateTime.now());
    final reference = data.minX * 12 < 60 ? 'WHO Child Growth Standards (2006)' : 'WHO Growth Reference (2007)';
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
                  Text(
                    context.tr('{sex} · age {age}', {
                      'sex': sexLabel(context, child.sex, bilingual: false),
                      'age': ageLabel(context, age),
                    }),
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final i in chartIndicators)
              ChoiceChip(
                label: Text(context.tr(i.label)),
                selected: i == _indicator,
                onSelected: (_) => setState(() => _indicator = i),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.lg, AppSpacing.lg, AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.sm),
                child: Text('${context.tr(_indicator.label)} (${GrowthChart.unit(_indicator)})', style: text.titleSmall),
              ),
              const SizedBox(height: AppSpacing.md),
              if (data.unavailable != null)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Text(context.tr(data.unavailable!), style: text.bodyMedium),
                )
              else ...[
                Semantics(
                  label: _summary(context, data),
                  child: GrowthChart(data: data, dateOfBirth: child.dateOfBirth),
                ),
                const SizedBox(height: AppSpacing.md),
                const Padding(
                  padding: EdgeInsets.only(left: AppSpacing.sm),
                  child: GrowthChartLegend(),
                ),
              ],
            ],
          ),
        ),
        if (data.unavailable == null) ...[
          const SizedBox(height: AppSpacing.md),
          _Summary(data: data, hasVisits: widget.visits.isNotEmpty, onAdd: () => _addVisit(context)),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(context.tr('Reference: {reference}', {'reference': context.tr(reference)}), textAlign: TextAlign.center, style: text.bodySmall),
        const SizedBox(height: AppSpacing.lg),
        const DisclaimerBanner(compact: true),
      ],
    );
  }

  void _addVisit(BuildContext context) => Navigator.of(context).pushNamed(
        AppRoutes.measurementForm,
        arguments: MeasurementFormArgs(child: widget.child),
      );

  String _summary(BuildContext context, GrowthChartData d) {
    final n = d.points.length;
    final base = context.tr(n == 1 ? '{indicator} chart with {n} visit.' : '{indicator} chart with {n} visits.',
        {'indicator': context.tr(d.indicator.label), 'n': n});
    if (n == 0) return base;
    return '$base ${context.tr('Latest z-score {z}.', {'z': formatZ(d.points.last.z)})}';
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.data, required this.hasVisits, required this.onAdd});

  final GrowthChartData data;
  final bool hasVisits;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final change = data.zChange;
    final falling = change != null && change <= -1;
    final bodyStyle = text.bodyMedium?.copyWith(color: AppColors.textPrimary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!data.hasPoints)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  hasVisits
                      ? context.tr(switch (data.indicator) {
                          GrowthIndicator.hfa =>
                            'No visit can be plotted on this chart yet. It needs a height with a plausible value.',
                          GrowthIndicator.wfa =>
                            'No visit can be plotted on this chart yet. It needs a weight with a plausible value, and no oedema.',
                          _ =>
                            'No visit can be plotted on this chart yet. It needs height and weight with plausible values, and no oedema.',
                        })
                      : context.tr('No measurements yet. Add a visit to start this child\'s growth chart.'),
                  style: bodyStyle,
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(label: context.tr('Add measurement'), icon: Icons.add_rounded, onPressed: onAdd),
              ],
            ),
          )
        else
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr('Latest visit'), style: text.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(context.tr('{value} {unit} · z-score {z}', {'value': data.points.last.value.toStringAsFixed(data.points.last.value >= 30 ? 1 : 2), 'unit': GrowthChart.unit(data.indicator), 'z': formatZ(data.points.last.z)}),
                  style: bodyStyle,
                ),
                if (change != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    context.tr('Change since the previous visit: {change} SD',
                        {'change': '${change > 0 ? '+' : ''}${change.toStringAsFixed(2)}'}),
                    style: text.bodySmall,
                  ),
                ],
                if (falling) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.trending_down_rounded, color: AppColors.warning),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(context.tr('Growth has dropped by about one SD or more since the previous visit. Re-check the measurements and review feeding and health.'),
                          style: bodyStyle,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        if (data.notPlotted > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.tr(
              data.notPlotted == 1
                  ? '{n} visit is not plotted: the value looks implausible or the child was outside the WHO ages.'
                  : '{n} visits are not plotted: the value looks implausible or the child was outside the WHO ages.',
              {'n': data.notPlotted},
            ),
            style: text.bodySmall,
          ),
        ],
      ],
    );
  }
}
