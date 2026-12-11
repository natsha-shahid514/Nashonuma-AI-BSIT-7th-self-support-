import 'package:material_ui/material_ui.dart';

import '../core/who/nutrition_status.dart';
import 'status_chip.dart';

/// Colours and icons for WHO assessment results.
extension SeverityStyle on Severity {
  StatusTone get tone => switch (this) {
    Severity.normal => StatusTone.success,
    Severity.watch => StatusTone.info,
    Severity.moderate => StatusTone.warning,
    Severity.severe => StatusTone.danger,
  };

  IconData get icon => switch (this) {
    Severity.normal => Icons.check_circle_rounded,
    Severity.watch => Icons.info_rounded,
    Severity.moderate => Icons.warning_amber_rounded,
    Severity.severe => Icons.error_rounded,
  };
}

extension AssessmentStyle on NutritionAssessment {
  /// Grey when nothing could be calculated and amber when only implausible
  /// values were found, so "normal" green is never shown without a real result.
  StatusTone get tone {
    if (!hasResults) return StatusTone.neutral;
    if (indicators.every((i) => i.implausible)) return StatusTone.warning;
    return severity.tone;
  }

  IconData get icon {
    if (!hasResults) return Icons.help_outline_rounded;
    if (indicators.every((i) => i.implausible)) return Icons.warning_amber_rounded;
    return severity.icon;
  }
}

/// A z-score for display: "+1.20", "-2.35", "0.00".
String formatZ(double z) => z > 0 ? '+${z.toStringAsFixed(2)}' : z.toStringAsFixed(2);
