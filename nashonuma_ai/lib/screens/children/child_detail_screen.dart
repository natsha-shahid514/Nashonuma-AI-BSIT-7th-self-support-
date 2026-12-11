import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../models/child.dart';
import '../../models/measurement.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../measurements/measurement_detail_screen.dart';
import '../measurements/measurement_form_screen.dart';
import '../../utils/age.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/child_tile.dart';
import '../../widgets/live_query.dart';
import '../../widgets/measurement_tile.dart';
import '../../widgets/section_header.dart';
import '../../widgets/state_views.dart';

/// A child's profile: details, measurement history, edit and delete.
class ChildDetailScreen extends StatelessWidget {
  const ChildDetailScreen({super.key, required this.childId});

  final int childId;

  Future<void> _confirmDelete(BuildContext context, Child child) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${child.code}?'),
        content: const Text('This permanently removes the profile and all of its measurements from this '
            'device. It cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await AppScope.of(context).children.delete(child.id!);
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text('${child.code} deleted')));
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).children;
    return LiveQuery<Child?>(
      listenables: [repo],
      load: () => repo.getById(childId),
      builder: (context, snapshot) {
        final child = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(child?.code ?? 'Child profile'),
            actions: [
              if (child != null) ...[
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => Navigator.of(context).pushNamed(AppRoutes.childForm, arguments: child),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _confirmDelete(context, child),
                ),
              ],
            ],
          ),
          body: switch (snapshot) {
            AsyncSnapshot(hasError: true) => const ErrorView(message: 'This profile could not be loaded.'),
            AsyncSnapshot(connectionState: ConnectionState.waiting) => const LoadingView(),
            _ when child == null => const EmptyStateView(
                icon: Icons.person_off_outlined,
                title: 'Profile not found',
                message: 'This child may have been deleted.',
              ),
            _ => _ProfileBody(child: child),
          },
        );
      },
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.child});

  final Child child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final age = Age.between(child.dateOfBirth, DateTime.now());
    final dateFormat = DateFormat('d MMM y');
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xxl),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ChildAvatar(sex: child.sex, size: 60),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(child.code, style: text.headlineSmall?.copyWith(letterSpacing: 0.8)),
                        Text('${child.sex.label} · ${child.sex.urdu}', style: text.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const Divider(),
              _InfoRow(
                label: 'Age',
                value: '${age.label}${child.dobEstimated ? ' (approx.)' : ''}',
              ),
              _InfoRow(
                label: 'Date of birth',
                value: '${dateFormat.format(child.dateOfBirth)}${child.dobEstimated ? ' · estimated' : ''}',
              ),
              _InfoRow(label: 'Registered', value: dateFormat.format(child.createdAt)),
              if (child.notes != null) _InfoRow(label: 'Notes', value: child.notes!),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _MeasurementsSection(child: child),
      ],
    );
  }
}

class _MeasurementsSection extends StatelessWidget {
  const _MeasurementsSection({required this.child});

  final Child child;

  void _open(BuildContext context, [Measurement? existing]) => Navigator.of(context).pushNamed(
        AppRoutes.measurementForm,
        arguments: MeasurementFormArgs(child: child, existing: existing),
      );

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).measurements;
    final text = Theme.of(context).textTheme;
    return LiveQuery<List<Measurement>>(
      listenables: [repo],
      queryKey: child.id,
      load: () => repo.forChild(child.id!),
      builder: (context, snapshot) {
        final history = snapshot.data ?? const <Measurement>[];
        final n = history.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: 'Measurements',
              subtitle: n == 0 ? 'Height, weight and MUAC across visits' : '$n ${n == 1 ? 'visit' : 'visits'}',
            ),
            AppButton(
              label: 'Add measurement',
              icon: Icons.add_rounded,
              onPressed: () => _open(context),
            ),
            if (n > 0) ...[
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Growth charts',
                icon: Icons.show_chart_rounded,
                variant: AppButtonVariant.outline,
                onPressed: () => Navigator.of(context).pushNamed(AppRoutes.growthCharts, arguments: child.id),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (snapshot.hasError)
              Text('Measurements could not be loaded.', style: text.bodyMedium?.copyWith(color: AppColors.danger))
            else if (snapshot.hasData && history.isEmpty)
              AppCard(child: Text('No measurements yet. Add the first visit above.', style: text.bodyMedium))
            else
              for (final m in history) ...[
                MeasurementTile(
                  measurement: m,
                  child: child,
                  assessment: AppScope.of(context).who.assessVisit(child, m),
                  onTap: () => Navigator.of(context).pushNamed(
                    AppRoutes.measurementDetail,
                    arguments: MeasurementDetailArgs(child: child, measurementId: m.id!),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
          ],
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: text.bodySmall)),
          Expanded(child: Text(value, style: text.bodyMedium?.copyWith(color: AppColors.textPrimary))),
        ],
      ),
    );
  }
}
