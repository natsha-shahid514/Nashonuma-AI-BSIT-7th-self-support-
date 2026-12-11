import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../l10n/format.dart';
import '../../l10n/translate.dart';
import '../../services/reminder_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';

/// Settings for the weekly "record measurements" reminder.
///
/// Per-child follow-up reminders are set from each child's profile.
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  /// Shown when the phone has notifications turned off for the app.
  static void showPermissionDenied(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(context.tr(
            'Notifications are turned off for Nashonuma-AI. Allow them in the phone\'s settings to get reminders.')),
        persist: false,
      ));
  }

  Future<void> _update(BuildContext context, WeeklyReminder value) async {
    final reminders = AppScope.of(context).reminders;
    final locale = Localizations.localeOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final deniedMessage = context.tr(
        'Notifications are turned off for Nashonuma-AI. Allow them in the phone\'s settings to get reminders.');
    final result = await reminders.setWeekly(value, locale);
    if (result == ReminderPermission.denied) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(deniedMessage), persist: false));
    }
  }

  Future<void> _pickTime(BuildContext context, WeeklyReminder w) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: w.hour, minute: w.minute),
      helpText: context.tr('Reminder time'),
    );
    if (picked != null && context.mounted) {
      await _update(context, w.copyWith(hour: picked.hour, minute: picked.minute));
    }
  }

  Future<void> _pickDay(BuildContext context, WeeklyReminder w) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.tr('Reminder day')),
        children: [
          for (var day = DateTime.monday; day <= DateTime.sunday; day++)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(day),
              child: Row(
                children: [
                  Expanded(child: Text(weekdayName(context, day))),
                  if (day == w.weekday) const Icon(Icons.check_rounded, color: AppColors.primary),
                ],
              ),
            ),
        ],
      ),
    );
    if (chosen != null && context.mounted) await _update(context, w.copyWith(weekday: chosen));
  }

  @override
  Widget build(BuildContext context) {
    final reminders = AppScope.of(context).reminders;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Reminders'))),
      body: ListenableBuilder(
        listenable: reminders,
        builder: (context, _) {
          final w = reminders.weekly;
          return ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xxl),
            children: [
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      value: w.enabled,
                      onChanged: (on) => _update(context, w.copyWith(enabled: on)),
                      secondary: const Icon(Icons.notifications_active_outlined, color: AppColors.primary),
                      title: Text(context.tr('Weekly reminder'), style: text.titleSmall),
                      subtitle: Text(context.tr('A notification to record growth measurements.'), style: text.bodySmall),
                    ),
                    if (w.enabled) ...[
                      const Divider(indent: 56),
                      ListTile(
                        leading: const Icon(Icons.event_repeat_rounded, color: AppColors.primary),
                        title: Text(context.tr('Day'), style: text.titleSmall),
                        subtitle: Text(weekdayName(context, w.weekday), style: text.bodySmall),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                        onTap: () => _pickDay(context, w),
                      ),
                      const Divider(indent: 56),
                      ListTile(
                        leading: const Icon(Icons.schedule_rounded, color: AppColors.primary),
                        title: Text(context.tr('Time'), style: text.titleSmall),
                        subtitle: Text(
                          TimeOfDay(hour: w.hour, minute: w.minute).format(context),
                          style: text.bodySmall,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                        onTap: () => _pickTime(context, w),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                color: AppColors.infoLight,
                borderColor: AppColors.info.withValues(alpha: 0.25),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded, color: AppColors.info),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        context.tr('Reminders never show a child\'s ID or name. To be reminded about one child, '
                            'open their profile and set a follow-up reminder. Android may show a reminder a few '
                            'minutes late to save battery.'),
                        style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
