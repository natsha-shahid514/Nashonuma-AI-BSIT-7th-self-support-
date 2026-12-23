import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../models/child.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/child_tile.dart';
import 'measurement_form_screen.dart';
import '../../l10n/translate.dart';

/// Asks which child to measure, then opens the measurement form for them.
///
/// Shows a message instead when no children are registered yet.
Future<void> startMeasurementForChild(BuildContext context) async {
  final navigator = Navigator.of(context);
  final chosen = await chooseChild(context, title: context.tr('Which child are you measuring?'));
  if (chosen != null) {
    navigator.pushNamed(AppRoutes.measurementForm, arguments: MeasurementFormArgs(child: chosen));
  }
}

/// Asks which child to show growth charts for, then opens them.
Future<void> startGrowthChartsForChild(BuildContext context) async {
  final navigator = Navigator.of(context);
  final chosen = await chooseChild(context, title: context.tr('Whose growth chart?'));
  if (chosen != null) navigator.pushNamed(AppRoutes.growthCharts, arguments: chosen.id);
}

/// Lets the user pick a registered child in a searchable sheet.
///
/// Returns null if they dismiss it; shows a message instead when no children
/// are registered yet.
Future<Child?> chooseChild(BuildContext context, {required String title}) async {
  final repo = AppScope.of(context).children;
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final children = await repo.list();
  if (!context.mounted) return null;
  if (children.isEmpty) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.tr('Register a child first.')),
          // With an action, snackbars stay until dismissed by default; let this one time out.
          persist: false,
          action: SnackBarAction(
            label: context.tr('Register'),
            onPressed: () => navigator.pushNamed(AppRoutes.childForm),
          ),
        ),
      );
    return null;
  }
  return showModalBottomSheet<Child>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _ChildPicker(title: title, children: children),
  );
}

class _ChildPicker extends StatefulWidget {
  const _ChildPicker({required this.title, required this.children});

  final String title;
  final List<Child> children;

  @override
  State<_ChildPicker> createState() => _ChildPickerState();
}

class _ChildPickerState extends State<_ChildPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.toUpperCase();
    final shown = widget.children
        .where((c) => q.isEmpty || c.code.contains(q) ||
            (c.notes?.toUpperCase().contains(q) ?? false) ||
            (c.name?.toUpperCase().contains(q) ?? false))
        .toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder: (context, controller) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: InputDecoration(
                      hintText: context.tr('Search by name, ID or notes'),
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: shown.isEmpty
                  ? Center(child: Text(context.tr('No matches'), style: Theme.of(context).textTheme.bodyMedium))
                  : ListView.separated(
                      controller: controller,
                      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
                      itemCount: shown.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, i) =>
                          ChildTile(child: shown[i], onTap: () => Navigator.of(context).pop(shown[i])),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
