import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Colour tones for status labels (e.g. screening categories in later phases).
enum StatusTone {
  success(AppColors.success, AppColors.successLight),
  warning(AppColors.warning, AppColors.warningLight),
  danger(AppColors.danger, AppColors.dangerLight),
  info(AppColors.info, AppColors.infoLight),
  neutral(AppColors.textSecondary, AppColors.surfaceMuted);

  const StatusTone(this.foreground, this.background);
  final Color foreground;
  final Color background;
}

/// A small pill label with a coloured dot.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.tone = StatusTone.neutral});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs + 2),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: tone.foreground, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.sm - 2),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: tone.foreground),
            ),
          ),
        ],
      ),
    );
  }
}
