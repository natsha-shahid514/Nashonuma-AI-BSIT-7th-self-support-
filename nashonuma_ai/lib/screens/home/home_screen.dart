import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_strings.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/disclaimer_banner.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_chip.dart';

/// Phase 1 home screen.
///
/// The full dashboard with navigation is built in Phase 2. Until then this
/// screen lists the planned modules and clearly marks them as not yet available.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _modules = <(IconData, String, String, int)>[
    (Icons.badge_outlined, 'Child profiles', 'Anonymised IDs, age and sex', 3),
    (Icons.straighten_rounded, 'Measurements', 'Height/length, weight, MUAC', 4),
    (Icons.insights_rounded, 'WHO assessment', 'Z-scores and growth indicators', 6),
    (Icons.psychology_alt_rounded, 'AI screening', 'Model-based screening support', 7),
    (Icons.show_chart_rounded, 'Growth charts', 'History across visits', 8),
    (Icons.notifications_active_outlined, 'Urdu guidance & reminders', 'Follow-up visits', 9),
    (Icons.picture_as_pdf_outlined, 'Reports', 'PDF and CSV export', 10),
  ];

  Future<void> _replayIntroduction(BuildContext context) async {
    await AppScope.of(context).preferences.setOnboardingComplete(false);
    if (!context.mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _Header()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.xxl),
            sliver: SliverList.list(
              children: [
                const DisclaimerBanner(),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(
                  title: 'Modules',
                  subtitle: 'These are added phase by phase during development.',
                ),
                for (final (icon, title, subtitle, phase) in _modules) ...[
                  AppCard(
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Icon(icon, color: AppColors.primary),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: text.titleSmall),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(subtitle, style: text.bodySmall),
                            ],
                          ),
                        ),
                        StatusChip(label: 'Phase $phase', tone: StatusTone.neutral),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'View introduction again',
                  icon: Icons.replay_rounded,
                  variant: AppButtonVariant.outline,
                  onPressed: () => _replayIntroduction(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.splashGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppRadius.xl)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BrandMark(size: 52, onDark: true),
              const SizedBox(height: AppSpacing.lg),
              Text('Welcome to ${AppStrings.appName}',
                  style: text.headlineSmall?.copyWith(color: AppColors.textOnDark)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                AppStrings.taglineUrdu,
                textDirection: TextDirection.rtl,
                style: AppTypography.urdu(text.bodyMedium)
                    .copyWith(color: AppColors.textOnDark.withValues(alpha: 0.85)),
              ),
              const SizedBox(height: AppSpacing.lg),
              const StatusChip(label: 'Dashboard arrives in Phase 2', tone: StatusTone.info),
            ],
          ),
        ),
      ),
    );
  }
}
