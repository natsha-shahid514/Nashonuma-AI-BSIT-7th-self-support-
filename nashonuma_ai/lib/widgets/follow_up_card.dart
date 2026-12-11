import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/format.dart';
import '../l10n/translate.dart';
import '../models/child.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/age.dart';
import 'app_button.dart';
import 'app_card.dart';

/// On a child's profile: set, change or remove the reminder for their next measurement.
class FollowUpCard extends StatelessWidget {
  const FollowUpCard({super.key, required this.child, this.today});

  final Child child;

  /// Fixed date for tests; defaults to today.
  final DateTime? today;

  DateTime get _today => dateOnly(today ?? DateTime.now());

  Future<void> _set(BuildContext context) async {
    final scope = AppScope.of(context);
    final locale = Localizations.localeOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final savedMessage = context.tr('Follow-up reminder set.');
    final noNotificationsMessage = context.tr(
      'Reminder saved, but notifications are turned off for Nashonuma-AI. Allow them in the phone\'s settings.',
    );
    final date = await _chooseDate(context);
    if (date == null) return;
    final allowed = await scope.reminders.setFollowUp(child.id!, date, locale);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(allowed ? savedMessage : noNotificationsMessage),
          persist: false,
        ),
      );
  }

  Future<DateTime?> _chooseDate(BuildContext context) async {
    final today = _today;
    final choice = await showModalBottomSheet<DateTime?>(
      context: context,
      showDragHandle: true,
      builder: (sheet) {
        Widget option(String label, DateTime date) => ListTile(
          leading: const Icon(
            Icons.event_available_outlined,
            color: AppColors.primary,
          ),
          title: Text(label),
          subtitle: Text(formatDate(sheet, date)),
          onTap: () => Navigator.of(sheet).pop(date),
        );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    AppSpacing.sm,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      sheet.tr('Remind me to measure again'),
                      style: Theme.of(sheet).textTheme.titleMedium,
                    ),
                  ),
                ),
                option(
                  sheet.tr('In 2 weeks'),
                  today.add(const Duration(days: 14)),
                ),
                option(
                  sheet.tr('In 1 month'),
                  DateTime(today.year, today.month + 1, today.day),
                ),
                option(
                  sheet.tr('In 3 months'),
                  DateTime(today.year, today.month + 3, today.day),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.calendar_month_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(sheet.tr('Choose a date')),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: sheet,
                      initialDate: today.add(const Duration(days: 30)),
                      firstDate: today.add(const Duration(days: 1)),
                      lastDate: DateTime(
                        today.year + 1,
                        today.month,
                        today.day,
                      ),
                    );
                    if (sheet.mounted) Navigator.of(sheet).pop(picked);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
    return choice;
  }

  @override
  Widget build(BuildContext context) {
    final reminders = AppScope.of(context).reminders;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: reminders,
      builder: (context, _) {
        final due = reminders.followUpFor(child.id!);
        final overdue = due != null && daysBetween(_today, due) <= 0;
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    overdue
                        ? Icons.notification_important_outlined
                        : Icons.notifications_none_rounded,
                    color: overdue ? AppColors.warning : AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      context.tr('Follow-up reminder'),
                      style: text.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (due == null) ...[
                Text(
                  context.tr(
                    'Get a notification when this child is due for the next measurement.',
                  ),
                  style: text.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: context.tr('Set follow-up reminder'),
                  icon: Icons.add_alert_outlined,
                  variant: AppButtonVariant.outline,
                  onPressed: () => _set(context),
                ),
              ] else ...[
                Text(
                  overdue
                      ? context.tr('Due {date}', {
                          'date': formatDate(context, due),
                        })
                      : context.tr('Reminder on {date}', {
                          'date': formatDate(context, due),
                        }),
                  style: text.bodyMedium?.copyWith(
                    color: overdue ? AppColors.warning : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.tr('Recording a new visit clears this reminder.'),
                  style: text.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: context.tr('Change'),
                        variant: AppButtonVariant.outline,
                        onPressed: () => _set(context),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppButton(
                        label: context.tr('Remove'),
                        variant: AppButtonVariant.text,
                        onPressed: () => reminders.clearFollowUp(child.id!),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
