import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../core/reports/csv_export.dart';
import '../../core/reports/pdf_report.dart';
import '../../l10n/translate.dart';
import '../../models/child.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/child_tile.dart';
import '../../widgets/live_query.dart';
import '../../widgets/section_header.dart';
import '../../widgets/state_views.dart';

enum _ReportAction { share, print }

/// Reports tab: a PDF growth report for one child, and a CSV export of everything.
///
/// Both leave the phone only when the user shares or prints them, after a
/// reminder that the file holds data about children.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static String _stamp(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  Future<bool> _confirmShare() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(dialog.tr('Share child data?')),
        content: Text(dialog.tr(
            'The file contains growth data about children, identified only by their anonymised IDs. '
            'Share it only with people who are allowed to see it.')),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialog).pop(false), child: Text(dialog.tr('Cancel'))),
          FilledButton(onPressed: () => Navigator.of(dialog).pop(true), child: Text(dialog.tr('Continue'))),
        ],
      ),
    );
    return ok ?? false;
  }

  /// Shows a progress dialog while [job] runs, and a message if it fails.
  Future<void> _withProgress(Future<void> Function() job) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final failed = context.tr('The report could not be created. Please try again.');
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
              const SizedBox(width: AppSpacing.lg),
              Expanded(child: Text(dialog.tr('Creating the report…'))),
            ],
          ),
        ),
      ),
    );
    try {
      await job();
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failed), persist: false));
    } finally {
      navigator.pop();
    }
  }

  Future<void> _exportCsv() async {
    final scope = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nothing = context.tr('There are no measurements to export yet.');
    if (!await _confirmShare()) return;
    await _withProgress(() async {
      final children = await scope.children.list();
      final data = <ChildVisits>[];
      for (final child in children) {
        data.add((child: child, visits: await scope.measurements.forChild(child.id!)));
      }
      if (data.every((d) => d.visits.isEmpty)) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(nothing), persist: false));
        return;
      }
      final csv = buildMeasurementsCsv(scope.who, data);
      await scope.exporter.shareCsv(csv, fileName: 'nashonuma_measurements_${_stamp(DateTime.now())}.csv');
    });
  }

  Future<void> _openChild(Child child) async {
    final action = await showModalBottomSheet<_ReportAction>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.sm),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(sheet.tr('Growth report for {code}', {'code': child.code}),
                      style: Theme.of(sheet).textTheme.titleMedium),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: AppColors.primary),
                title: Text(sheet.tr('Share report')),
                subtitle: Text(sheet.tr('Share the PDF with another app')),
                onTap: () => Navigator.of(sheet).pop(_ReportAction.share),
              ),
              ListTile(
                leading: const Icon(Icons.print_outlined, color: AppColors.primary),
                title: Text(sheet.tr('Print or save as PDF')),
                subtitle: Text(sheet.tr('Preview the report, then print it or save it on the phone')),
                onTap: () => Navigator.of(sheet).pop(_ReportAction.print),
              ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    await _childReport(child, action);
  }

  Future<void> _childReport(Child child, _ReportAction action) async {
    final scope = AppScope.of(context);
    final locale = Localizations.localeOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final noVisits = context.tr('This child has no measurements yet. Add a visit first.');
    final reportName = '${context.tr('Growth report')} ${child.code}';
    final visits = await scope.measurements.forChild(child.id!);
    if (visits.isEmpty) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(noVisits), persist: false));
      return;
    }
    if (!mounted || !await _confirmShare()) return;
    final now = DateTime.now();
    await _withProgress(() async {
      final bytes = await buildChildReport(
        child: child,
        visits: visits,
        who: scope.who,
        screening: scope.screening,
        fonts: await ReportFonts.load(rootBundle),
        locale: locale,
        generatedOn: now,
      );
      switch (action) {
        case _ReportAction.share:
          await scope.exporter.sharePdf(bytes, fileName: 'nashonuma_report_${child.code}_${_stamp(now)}.pdf');
        case _ReportAction.print:
          await scope.exporter.printPdf(bytes, name: reportName);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).children;
    final measurements = AppScope.of(context).measurements;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Reports'))),
      body: LiveQuery<List<Child>>(
        listenables: [repo, measurements],
        queryKey: _query,
        load: () => repo.list(query: _query),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: context.tr('The children list could not be loaded.'));
          }
          if (!snapshot.hasData) return const LoadingView();
          final children = snapshot.data!;
          if (children.isEmpty && _query.isEmpty) {
            return EmptyStateView(
              icon: Icons.description_outlined,
              title: context.tr('No reports yet'),
              message: context.tr(
                  'Once children have been screened, you can create PDF reports and export data as CSV from here.'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xxl),
            itemCount: 2 + (children.isEmpty ? 1 : children.length),
            separatorBuilder: (_, i) => SizedBox(height: i == 0 ? AppSpacing.xl : AppSpacing.md),
            itemBuilder: (context, i) {
              if (i == 0) {
                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.table_chart_outlined, color: AppColors.primary),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(child: Text(context.tr('Export all data'), style: text.titleSmall)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        context.tr('One CSV file with every visit of every child: anonymised ID, age, measurements '
                            'and WHO z-scores, for spreadsheets and analysis. Dates of birth and notes are left out.'),
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: context.tr('Export CSV'),
                        icon: Icons.file_download_outlined,
                        variant: AppButtonVariant.outline,
                        onPressed: _exportCsv,
                      ),
                    ],
                  ),
                );
              }
              if (i == 1) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(
                      title: context.tr('Child reports'),
                      subtitle: context.tr(
                          'Choose a child to create a PDF report with the latest WHO result, all visits and growth charts.'),
                    ),
                    TextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v.trim()),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: context.tr('Search by ID or notes'),
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: context.tr('Clear search'),
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => setState(() {
                                  _search.clear();
                                  _query = '';
                                }),
                              ),
                      ),
                    ),
                  ],
                );
              }
              if (children.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Text(
                    context.tr('No child ID or note contains "{_query}".', {'_query': _query}),
                    style: text.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                );
              }
              final child = children[i - 2];
              return ChildTile(child: child, onTap: () => _openChild(child));
            },
          );
        },
      ),
    );
  }
}
