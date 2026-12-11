import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../services/app_lock_service.dart';
import '../../services/secure_screen.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/app_strings.dart';
import '../../widgets/app_card.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/disclaimer_banner.dart';
import '../../widgets/status_chip.dart';
import '../lock/pin_setup_screen.dart';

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
          'Children are identified by anonymised IDs, not names. Records are kept only '
          'in this app\'s private storage on this device. They are excluded from Android '
          'cloud backup and phone-to-phone transfer, and are only shared when you export '
          'a report yourself. Turn on App lock to require a PIN.',
        ),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
      ),
    );
  }

  void _showReferences(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Growth references'),
        content: const SingleChildScrollView(
          child: Text(
            'Z-scores and categories follow the World Health Organization:\n\n'
            '• Birth to under 5 years: WHO Child Growth Standards (2006).\n'
            '• 5 to under 19 years: WHO Growth Reference (2007).\n'
            '• Acute malnutrition at 6–59 months also uses MUAC: below 11.5 cm is severe, '
            'below 12.5 cm is moderate.\n\n'
            'Results are screening support. They are not a diagnosis.',
          ),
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
          const _GroupLabel('Security'),
          const _SecurityGroup(),
          const _GroupLabel('About'),
          _SettingsGroup(
            children: [
              _SettingsTile(
                icon: Icons.straighten_rounded,
                title: 'Growth references',
                subtitle: 'WHO 2006 standards and 2007 reference',
                onTap: () => _showReferences(context),
              ),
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
    child: Text(
      label.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
    ),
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
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const Divider(indent: 56), children[i]],
      ],
    ),
  );
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.icon, required this.title, this.subtitle, this.trailing, this.onTap});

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
      trailing:
          trailing ??
          (onTap != null ? const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted) : null),
    );
  }
}

/// App lock on/off, change PIN, auto-lock delay and hiding the app in recents.
class _SecurityGroup extends StatelessWidget {
  const _SecurityGroup();

  static String delayLabel(Duration d) => d == Duration.zero
      ? 'Immediately'
      : '${d.inMinutes} ${d.inMinutes == 1 ? 'minute' : 'minutes'} in the background';

  Future<void> _toggleLock(BuildContext context, AppLockService lock, bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    final done = await PinSetupScreen.open(context, on ? PinSetupMode.create : PinSetupMode.disable);
    if (done) {
      messenger.showSnackBar(SnackBar(content: Text(on ? 'App lock is on' : 'App lock is off')));
    }
  }

  Future<void> _chooseDelay(BuildContext context, AppLockService lock) async {
    final chosen = await showDialog<Duration>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Ask for PIN'),
        children: [
          for (final d in AppLockService.lockAfterChoices)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(d),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      d == Duration.zero ? 'Every time the app is reopened' : 'After ${delayLabel(d)}',
                    ),
                  ),
                  if (d == lock.lockAfter) const Icon(Icons.check_rounded, color: AppColors.primary),
                ],
              ),
            ),
        ],
      ),
    );
    if (chosen != null) await lock.setLockAfter(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final lock = AppScope.of(context).lock;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: lock,
      builder: (context, _) => _SettingsGroup(
        children: [
          SwitchListTile(
            value: lock.isEnabled,
            onChanged: (on) => _toggleLock(context, lock, on),
            secondary: const Icon(Icons.lock_outline_rounded, color: AppColors.primary),
            title: Text('App lock', style: text.titleSmall),
            subtitle: Text(
              lock.isEnabled
                  ? 'A ${AppLockService.pinLength}-digit PIN is required'
                  : 'Protect child records with a PIN',
              style: text.bodySmall,
            ),
          ),
          if (lock.isEnabled) ...[
            _SettingsTile(
              icon: Icons.password_rounded,
              title: 'Change PIN',
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                if (await PinSetupScreen.open(context, PinSetupMode.change)) {
                  messenger.showSnackBar(const SnackBar(content: Text('PIN changed')));
                }
              },
            ),
            _SettingsTile(
              icon: Icons.timer_outlined,
              title: 'Ask for PIN',
              subtitle: lock.lockAfter == Duration.zero
                  ? 'Every time the app is reopened'
                  : 'After ${delayLabel(lock.lockAfter)}',
              onTap: () => _chooseDelay(context, lock),
            ),
          ],
          SwitchListTile(
            value: lock.secureScreen,
            onChanged: (on) async {
              await lock.setSecureScreen(on);
              await SecureScreen.apply(on);
            },
            secondary: const Icon(Icons.visibility_off_outlined, color: AppColors.primary),
            title: Text('Hide in recent apps', style: text.titleSmall),
            subtitle: Text('Also blocks screenshots of the app', style: text.bodySmall),
          ),
        ],
      ),
    );
  }
}
