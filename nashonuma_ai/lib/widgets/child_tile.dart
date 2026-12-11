import 'package:material_ui/material_ui.dart';

import '../models/child.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../l10n/format.dart';
import '../l10n/translate.dart';
import '../utils/age.dart';
import 'app_card.dart';

/// Round icon standing in for a child's photo (no photos are stored).
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({super.key, required this.sex, this.size = 46});

  final Sex sex;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: sex == Sex.male ? AppColors.primaryLight : AppColors.secondaryLight,
          shape: BoxShape.circle,
        ),
        child: Icon(
          sex == Sex.male ? Icons.boy_rounded : Icons.girl_rounded,
          size: size * 0.6,
          color: sex == Sex.male ? AppColors.primary : AppColors.secondaryDark,
        ),
      );
}

/// One child in a list: anonymised ID, sex and current age.
class ChildTile extends StatelessWidget {
  const ChildTile({super.key, required this.child, required this.onTap, this.today});

  final Child child;
  final VoidCallback onTap;

  /// Fixed "today" for tests.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final age = Age.between(child.dateOfBirth, today ?? DateTime.now());
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Row(
        children: [
          ChildAvatar(sex: child.sex),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(child.code, style: text.titleSmall?.copyWith(letterSpacing: 0.6)),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                    '${sexLabel(context, child.sex)} · ${ageLabel(context, age)}'
                    '${child.dobEstimated ? ' ${context.tr('(approx.)')}' : ''}',
                    style: text.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
