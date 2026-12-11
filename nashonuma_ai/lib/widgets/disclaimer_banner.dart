import 'package:material_ui/material_ui.dart';

import '../l10n/translate.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/app_strings.dart';
import 'bilingual_text.dart';

/// The "screening support, not diagnosis" notice. Shown wherever results appear.
class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.health_and_safety_outlined, color: AppColors.warning),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr(AppStrings.disclaimerTitle),
                    style: text.titleSmall?.copyWith(color: AppColors.textPrimary)),
                const SizedBox(height: AppSpacing.xs),
                compact
                    ? Text(context.tr(AppStrings.disclaimer), style: text.bodySmall?.copyWith(color: AppColors.textSecondary))
                    : BilingualText(
                        english: AppStrings.disclaimer,
                        urdu: AppStrings.disclaimerUrdu,
                        style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
