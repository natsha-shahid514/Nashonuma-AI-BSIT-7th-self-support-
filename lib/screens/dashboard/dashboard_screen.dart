import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../models/child.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/child_tile.dart';
import '../../widgets/disclaimer_banner.dart';
import '../../widgets/important_notice.dart';
import '../../widgets/live_query.dart';
import '../../widgets/section_header.dart';
import '../measurements/child_picker_sheet.dart';
import '../shell/main_shell.dart';
import 'dashboard_summary.dart';
import '../../l10n/format.dart';
import '../../l10n/translate.dart';

/// Home tab: greeting, summary counts, quick actions and recent registrations.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenTab, this.now});

  /// Switches the bottom-bar tab (e.g. a quick action that opens Reports).
  final ValueChanged<AppTab> onOpenTab;

  /// Fixed time for tests; defaults to the current time.
  final DateTime? now;

  static const recentLimit = 3;

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).children;
    final measurements = AppScope.of(context).measurements;
    final reminders = AppScope.of(context).reminders;
    return LiveQuery<(DashboardSummary, List<Child>)>(
      // Deleting a child also deletes their measurements, so listen to both.
      listenables: [repo, measurements, reminders],
      load: () async {
        final count = await repo.count();
        final measurementsCount = await measurements.count();
        final recent = await repo.list(limit: recentLimit);
        return (DashboardSummary(childrenCount: count, measurementsCount: measurementsCount, followUpsDue: reminders.followUpsDue()), recent);
      },
      builder: (context, snapshot) {
        final (summary, recent) = snapshot.data ?? (DashboardSummary.empty, const <Child>[]);
        final loaded = snapshot.hasData;
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _Header(now: now ?? DateTime.now(), summary: summary)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.xxl),
              sliver: SliverList.list(
                children: [
                  const ImportantNotice(),
                  const SizedBox(height: AppSpacing.xl),
                  if (loaded && !summary.hasChildren) ...[
                    const _GettingStartedCard(),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                  SectionHeader(title: context.tr('Quick actions')),
                  _QuickActions(onOpenTab: onOpenTab),
                  const SizedBox(height: AppSpacing.xl),
                  SectionHeader(
                    title: context.tr('Recently registered'),
                    trailing: recent.isEmpty
                        ? null
                        : TextButton(
                            onPressed: () => onOpenTab(AppTab.children),
                            child: Text(context.tr('See all')),
                          ),
                  ),
                  if (recent.isEmpty)
                    const _RecentActivityEmpty()
                  else
                    for (final child in recent) ...[
                      ChildTile(
                        child: child,
                        onTap: () => Navigator.of(context).pushNamed(AppRoutes.childDetail, arguments: child.id),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  const SizedBox(height: AppSpacing.xl),
                  const DisclaimerBanner(compact: true),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

void _openRegistration(BuildContext context) => Navigator.of(context).pushNamed(AppRoutes.childForm);

String greetingFor(DateTime time) => switch (time.hour) {
      < 12 => 'Good morning',
      < 17 => 'Good afternoon',
      _ => 'Good evening',
    };

class _Header extends StatelessWidget {
  const _Header({required this.now, required this.summary});

  final DateTime now;
  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final onDarkMuted = AppColors.textOnDark.withValues(alpha: 0.85);
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.splashGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppRadius.xl)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const BrandMark(size: 40, onDark: true),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(appNameText(context),
                        style: text.titleMedium?.copyWith(color: AppColors.textOnDark)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(context.tr(greetingFor(now)),
                  style: text.headlineSmall?.copyWith(color: AppColors.textOnDark)),
              const SizedBox(height: AppSpacing.xxs),
              Text(formatDate(context, now, 'EEEE, d MMMM y'),
                  style: text.bodyMedium?.copyWith(color: onDarkMuted)),
              if (!context.isUrdu)
                Text(
                  'السلام علیکم',
                  textDirection: TextDirection.rtl,
                  style: AppTypography.urdu(text.bodyMedium).copyWith(color: onDarkMuted),
                ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(child: _StatTile(value: summary.childrenCount, label: context.tr('Children'))),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: _StatTile(value: summary.measurementsCount, label: context.tr('Measurements'))),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: _StatTile(value: summary.followUpsDue, label: context.tr('Follow-ups due'))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.textOnDark.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.textOnDark.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$value', style: text.headlineSmall?.copyWith(color: AppColors.textOnDark)),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: AppColors.textOnDark.withValues(alpha: 0.85)),
            ),
          ],
        ),
      ),
    );
  }
}

class _GettingStartedCard extends StatelessWidget {
  const _GettingStartedCard();

  static const _steps = [
    ('Register a child', 'Name (optional), date of birth and sex'),
    ('Record measurements', 'Height or length, weight and MUAC'),
    ('Review the screening', 'WHO z-scores and status'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('Getting started'), style: text.titleMedium),
          const SizedBox(height: AppSpacing.xxs),
          Text(context.tr('Three steps to your first growth screening.'), style: text.bodySmall),
          const SizedBox(height: AppSpacing.lg),
          for (final (i, (title, subtitle)) in _steps.indexed) ...[
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                  child: Text('${i + 1}', style: text.labelMedium?.copyWith(color: AppColors.primary)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr(title), style: text.titleSmall),
                      Text(context.tr(subtitle), style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          const SizedBox(height: AppSpacing.xs),
          AppButton(
            label: context.tr('Register first child'),
            icon: Icons.person_add_alt_1_rounded,
            onPressed: () => _openRegistration(context),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onOpenTab});

  final ValueChanged<AppTab> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickAction(Icons.person_add_alt_1_rounded, context.tr('Register child'), AppColors.primary,
          () => _openRegistration(context)),
      _QuickAction(Icons.straighten_rounded, context.tr('New measurement'), AppColors.secondary,
          () => startMeasurementForChild(context)),
      _QuickAction(Icons.show_chart_rounded, context.tr('Growth charts'), AppColors.info,
          () => startGrowthChartsForChild(context)),
      _QuickAction(Icons.description_rounded, context.tr('Reports'), AppColors.success,
          () => onOpenTab(AppTab.reports)),
    ];
    return Column(
      children: [
        for (var row = 0; row < actions.length; row += 2) ...[
          if (row > 0) const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: actions[row]),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: actions[row + 1]),
            ],
          ),
        ],
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(this.icon, this.label, this.color, this.onTap);

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall),
        ],
      ),
    );
  }
}

class _RecentActivityEmpty extends StatelessWidget {
  const _RecentActivityEmpty();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.history_rounded, color: AppColors.textMuted),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(context.tr('No children registered yet. New registrations will appear here.'),
                style: text.bodyMedium),
          ),
        ],
      ),
    );
  }
}
