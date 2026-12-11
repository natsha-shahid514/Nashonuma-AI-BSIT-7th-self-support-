import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import 'onboarding_content.dart';

/// Illustration for one slide: concentric circles, a central icon tile
/// and two floating labels.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({super.key, required this.slide, required this.size});

  final OnboardingSlide slide;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _circle(size, slide.accentLight.withValues(alpha: 0.55)),
          _circle(size * 0.74, slide.accentLight),
          Container(
            width: size * 0.42,
            height: size * 0.42,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [slide.accent, Color.lerp(slide.accent, AppColors.secondary, 0.55)!],
              ),
              borderRadius: BorderRadius.circular(size * 0.12),
              boxShadow: [
                BoxShadow(
                  color: slide.accent.withValues(alpha: 0.3),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Icon(slide.icon, color: AppColors.textOnDark, size: size * 0.2),
          ),
          Positioned(
            top: size * 0.12,
            left: 0,
            child: _Badge(icon: slide.badges[0].$1, label: slide.badges[0].$2, color: slide.accent),
          ),
          Positioned(
            bottom: size * 0.12,
            right: 0,
            child: _Badge(icon: slide.badges[1].$1, label: slide.badges[1].$2, color: slide.accent),
          ),
        ],
      ),
    );
  }

  Widget _circle(double d, Color color) => Container(
        width: d,
        height: d,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.xs + 2),
          Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
