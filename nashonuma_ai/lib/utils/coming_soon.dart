import 'package:material_ui/material_ui.dart';

/// Tells the user that a feature is not built yet and which phase adds it.
///
/// Used by buttons whose screens arrive in later development phases, so every
/// visible control responds instead of silently doing nothing.
void showComingSoon(BuildContext context, String feature, int phase) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('$feature is added in Phase $phase.'),
        duration: const Duration(seconds: 2),
      ),
    );
}
