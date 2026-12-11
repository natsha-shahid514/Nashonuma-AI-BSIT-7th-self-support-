import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'severity_style.dart';
import 'status_chip.dart';
import '../l10n/translate.dart';

/// A scale from -4 to +4 SD with ticks at -3, -2, 0, +2 and +3 and a marker
/// at [z]. Values beyond the scale sit at its end.
class ZScoreBar extends StatelessWidget {
  const ZScoreBar({super.key, required this.z, required this.tone});

  final double z;
  final StatusTone tone;

  static const double min = -4;
  static const double max = 4;
  static const _ticks = [-3.0, -2.0, 0.0, 2.0, 3.0];

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textMuted);
    return Semantics(
      label: context.tr('Z-score {z} on a scale from -4 to +4', {'z': formatZ(z)}),
      excludeSemantics: true,
      child: SizedBox(
        height: 42,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            double at(double v) => (v.clamp(min, max) - min) / (max - min) * width;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 11,
                  height: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                for (final t in _ticks) ...[
                  Positioned(
                    left: at(t) - 0.5,
                    top: 7,
                    width: 1,
                    height: 16,
                    child: const ColoredBox(color: AppColors.border),
                  ),
                  Positioned(
                    left: at(t) - 16,
                    width: 32,
                    top: 26,
                    child: Text(
                      t == 0 ? '0' : (t > 0 ? '+${t.toInt()}' : '${t.toInt()}'),
                      textAlign: TextAlign.center,
                      style: labelStyle,
                    ),
                  ),
                ],
                Positioned(
                  left: at(z) - 9,
                  top: 6,
                  width: 18,
                  height: 18,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tone.foreground,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 3),
                      boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4)],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
