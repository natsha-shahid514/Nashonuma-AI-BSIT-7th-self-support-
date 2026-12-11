import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/app_strings.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/disclaimer_banner.dart';
import '../../widgets/status_chip.dart';

/// Settings tab: app information, upcoming preferences and the introduction replay.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _replayIntroduction(BuildContext context) async {
    await AppScope.of(context).preferences.setOnboardingComplete(false);
    if (!context.mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.onboarding);
  }

  void _showPrivacy(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy & data'),
        content: const Text(
          'Children are identified by anonymised IDs, not names. Records are kept '
          'on this device and are only shared when you export a report yourself.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xxl),
        children: [
          AppCard(
            child: Row(
              children: [
                const BrandMark(size: 52),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.appName, style: text.titleMedium),
                      Text('Version ${AppStrings.appVersion}', style: text.bodySmall),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(AppStrings.institution, style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const _GroupLabel('Preferences'),
          const _SettingsGroup(
            children: [
              _SettingsTile(
                icon: Icons.translate_rounded,
                title: 'Language',
                subtitle: 'English with Urdu',
                trailing: StatusChip(label: 'Phase 9'),
              ),
              _SettingsTile(
                icon: Icons.notifications_none_rounded,
                title: 'Follow-up reminders',
                subtitle: 'Notifications for due visits',
                trailing: StatusChip(label: 'Phase 9'),
              ),
            ],
          ),
          const _GroupLabel('About'),
          _SettingsGroup(
            children: [
              _SettingsTile(
                icon: Icons.lock_outline_rounded,
                title: 'Privacy & data',
                onTap: () => _showPrivacy(context),
              ),
              _SettingsTile(
                icon: Icons.replay_rounded,
                title: 'View introduction again',
                onTap: () => _replayIntroduction(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const DisclaimerBanner(),
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.xl, 0, AppSpacing.sm),
        child: Text(label.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textMuted)),
      );
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(indent: 56),
              children[i],
            ],
          ],
        ),
      );
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: text.titleSmall),
      subtitle: subtitle == null ? null : Text(subtitle!, style: text.bodySmall),
      trailing: trailing ??
          (onTap != null ? const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted) : null),
    );
  }
}
