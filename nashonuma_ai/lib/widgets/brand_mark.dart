import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/translate.dart';

import '../theme/app_colors.dart';

/// The Nashonuma-AI logo: rising growth bars with a growth curve,
/// drawn in code so it stays sharp at any size.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 72, this.onDark = false});

  final double size;

  /// White tile with brand-coloured marks, for use on the gradient splash.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('Nashonuma-AI logo'),
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _BrandMarkPainter(onDark: onDark)),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  _BrandMarkPainter({required this.onDark});

  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;
    final tile = RRect.fromRectAndRadius(rect, Radius.circular(s * 0.28));

    final tilePaint = Paint();
    if (onDark) {
      tilePaint.color = AppColors.surface;
    } else {
      tilePaint.shader = AppColors.brandGradient.createShader(rect);
    }
    canvas.drawRRect(tile, tilePaint);

    final markColor = onDark ? AppColors.primary : AppColors.surface;
    final accent = onDark ? AppColors.secondary : AppColors.secondaryLight;

    // Three rising bars.
    final barPaint = Paint()..color = markColor.withValues(alpha: 0.9);
    final barWidth = s * 0.13;
    final baseY = s * 0.76;
    final heights = [0.2, 0.32, 0.46];
    for (var i = 0; i < 3; i++) {
      final left = s * 0.22 + i * (barWidth + s * 0.07);
      canvas.drawRRect(
        RRect.fromLTRBR(left, baseY - s * heights[i], left + barWidth, baseY,
            Radius.circular(barWidth * 0.45)),
        barPaint,
      );
    }

    // Growth curve rising above the bars.
    final curve = Path()
      ..moveTo(s * 0.18, s * 0.5)
      ..cubicTo(s * 0.38, s * 0.46, s * 0.52, s * 0.36, s * 0.76, s * 0.2);
    canvas.drawPath(
      curve,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.055
        ..strokeCap = StrokeCap.round,
    );

    // Dot at the end of the curve (the latest measurement).
    canvas.drawCircle(Offset(s * 0.78, s * 0.19), s * 0.07, Paint()..color = accent);
    canvas.drawCircle(
      Offset(s * 0.78, s * 0.19),
      s * 0.07,
      Paint()
        ..color = markColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.025,
    );

    // Subtle sheen in the top-left corner.
    canvas.drawArc(
      Rect.fromCircle(center: Offset(s * 0.1, s * 0.1), radius: s * 0.5),
      0, math.pi / 2, true,
      Paint()..color = const Color(0x14FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_BrandMarkPainter oldDelegate) => oldDelegate.onDark != onDark;
}
