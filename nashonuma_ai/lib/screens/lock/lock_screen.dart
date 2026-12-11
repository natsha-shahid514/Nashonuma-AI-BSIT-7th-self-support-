import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../services/app_lock_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/pin_pad.dart';
import '../../l10n/format.dart';
import '../../l10n/translate.dart';

/// Full-screen PIN prompt shown on app start and after time in the background.
///
/// Back cannot dismiss it. "Forgot PIN?" offers to erase all data on the
/// device, which is the only way past the lock without the PIN.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  /// An opaque route that cannot be popped by the back button.
  static Route<void> route() => PageRouteBuilder<void>(
    settings: const RouteSettings(name: '/lock'),
    opaque: true,
    transitionDuration: const Duration(milliseconds: 200),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (_, _, _) => const LockScreen(),
    transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
  );

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String? _message;
  bool _isError = false;
  Duration? _pause;
  Timer? _ticker;

  AppLockService get _lock => AppScope.of(context).lock;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refreshPause(rebuild: false);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Shows and counts down any active pause after too many wrong PINs.
  void _refreshPause({bool rebuild = true}) {
    final remaining = _lock.pauseRemaining;
    if (rebuild) {
      setState(() => _pause = remaining);
    } else {
      _pause = remaining;
    }
    _ticker?.cancel();
    if (remaining != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        final left = _lock.pauseRemaining;
        if (!mounted) return;
        setState(() {
          _pause = left;
          if (left == null) _message = null;
        });
        if (left == null) _ticker?.cancel();
      });
    }
  }

  Future<void> _check(String pin) async {
    final result = await _lock.verify(pin);
    if (!mounted) return;
    switch (result) {
      case PinAccepted():
        Navigator.of(context).pop();
      case PinRejected(attemptsBeforePause: 0):
        setState(() {
          _isError = true;
          _message = context.tr('Too many wrong attempts.');
        });
        _refreshPause();
      case PinRejected(:final attemptsBeforePause):
        setState(() {
          _isError = true;
          _message = context.tr(
            attemptsBeforePause == 1
                ? 'Wrong PIN. {n} try left before a pause.'
                : 'Wrong PIN. {n} tries left before a pause.',
            {'n': attemptsBeforePause},
          );
        });
      case PinLockedOut():
        _refreshPause();
    }
  }

  Future<void> _forgotPin() async {
    final first = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.lock_reset_rounded, color: AppColors.danger),
        title: Text(context.tr('Forgot your PIN?')),
        content: Text(context.tr('The PIN cannot be recovered. The only way to use the app again is to erase all children and measurements stored on this device and start fresh.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(context.tr('Cancel'))),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: Text(context.tr('Erase data')),
          ),
        ],
      ),
    );
    if (first != true || !mounted) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Erase everything?')),
        content: Text(context.tr('All child profiles and measurements will be permanently deleted. This cannot be undone.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(context.tr('Keep data'))),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger, minimumSize: const Size(64, 44)),
            child: Text(context.tr('Erase everything')),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final scope = AppScope.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final erasedMessage = context.tr('All data erased. App lock is off.');
    await scope.children.deleteAll();
    await scope.reminders.clearAllFollowUps();
    await scope.lock.disable();
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(erasedMessage)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pause = _pause;
    final status = pause != null
        ? context.tr('Try again in {time}.', {'time': formatPause(context, pause)})
        : (_message ?? context.tr('Enter your {n}-digit PIN', {'n': AppLockService.pinLength}));
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandMark(size: 56),
                  const SizedBox(height: AppSpacing.md),
                  Text(appNameText(context), style: text.titleLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: AppSpacing.xs),
                      Text(context.tr('Locked'), style: text.bodySmall),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    status,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(
                      color: (_isError || pause != null) ? AppColors.danger : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PinPad(
                    length: AppLockService.pinLength,
                    enabled: pause == null,
                    hasError: _isError,
                    onCompleted: _check,
                  ),
                  TextButton(onPressed: _forgotPin, child: Text(context.tr('Forgot PIN?'))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "30 s", "2 min" or "2 min 5s", in the app's language.
String formatPause(BuildContext context, Duration d) {
  final s = d.inSeconds + (d.inMilliseconds % 1000 > 0 ? 1 : 0);
  if (s < 60) return context.tr('{s} s', {'s': s});
  final m = s ~/ 60, rest = s % 60;
  return rest == 0
      ? context.tr('{m} min', {'m': m})
      : context.tr('{m} min {s}s', {'m': m, 's': rest});
}
