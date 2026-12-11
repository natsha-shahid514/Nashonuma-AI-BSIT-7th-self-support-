import 'package:material_ui/material_ui.dart';

import '../l10n/translate.dart';
import '../theme/app_typography.dart';

/// An English line with its simple Urdu translation underneath.
/// The Urdu line is always laid out right-to-left.
class BilingualText extends StatelessWidget {
  const BilingualText({
    super.key,
    required this.english,
    required this.urdu,
    this.style,
    this.urduStyle,
    this.textAlign = TextAlign.start,
    this.gap = 4,
  });

  final String english;
  final String urdu;
  final TextStyle? style;
  final TextStyle? urduStyle;
  final TextAlign textAlign;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyMedium;
    // In Urdu mode the Urdu line is the text itself, so there is nothing to put beside it.
    if (context.isUrdu) {
      return Text(urdu, style: urduStyle ?? style, textAlign: textAlign);
    }
    final crossAxis = switch (textAlign) {
      TextAlign.center => CrossAxisAlignment.center,
      TextAlign.end || TextAlign.right => CrossAxisAlignment.end,
      _ => CrossAxisAlignment.stretch,
    };
    return Column(
      crossAxisAlignment: crossAxis,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(english, style: base, textAlign: textAlign),
        SizedBox(height: gap),
        Text(
          urdu,
          style: urduStyle ?? AppTypography.urdu(base),
          textAlign: textAlign == TextAlign.center ? TextAlign.center : TextAlign.right,
          textDirection: TextDirection.rtl,
        ),
      ],
    );
  }
}
