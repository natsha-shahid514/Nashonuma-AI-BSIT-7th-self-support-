import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../l10n/translate.dart';
import '../../services/app_lock_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/pin_pad.dart';
import 'lock_screen.dart' show formatPause;

enum PinSetupMode {
  /// Turn the lock on with a new PIN.
  create,

  /// Check the current PIN, then set a new one.
  change,

  /// Check the current PIN, then turn the lock off.
  disable,
}

enum _Step { current, enterNew, confirmNew }

/// Sets, changes or removes the app PIN. Pops with `true` when done.
class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key, required this.mode});

  final PinSetupMode mode;

  static Future<bool> open(BuildContext context, PinSetupMode mode) async =>
      await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => PinSetupScreen(mode: mode))) ??
      false;

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  late _Step _step = widget.mode == PinSetupMode.create ? _Step.enterNew : _Step.current;
  String? _firstEntry;
  String? _error;

  AppLockService get _lock => AppScope.of(context).lock;

  String get _title => switch (widget.mode) {
    PinSetupMode.create => context.tr('Set up app lock'),
    PinSetupMode.change => context.tr('Change PIN'),
    PinSetupMode.disable => context.tr('Turn off app lock'),
  };

  String get _prompt => switch (_step) {
    _Step.current => context.tr('Enter your current PIN'),
    _Step.enterNew => context.tr('Choose a {n}-digit PIN', {'n': AppLockService.pinLength}),
    _Step.confirmNew => context.tr('Enter the same PIN again'),
  };

  Future<void> _onPin(String pin) async {
    switch (_step) {
      case _Step.current:
        final result = await _lock.verify(pin);
        if (!mounted) return;
        switch (result) {
          case PinAccepted():
            if (widget.mode == PinSetupMode.disable) {
              await _lock.disable();
              if (mounted) Navigator.of(context).pop(true);
            } else {
              setState(() {
                _step = _Step.enterNew;
                _error = null;
              });
            }
          case PinRejected(:final attemptsBeforePause):
            setState(
              () => _error = attemptsBeforePause == 0
                  ? context.tr('Too many wrong attempts. Try again in {time}.',
                      {'time': formatPause(context, Duration(seconds: _lock.pauseRemaining?.inSeconds ?? 30))})
                  : context.tr(
                      attemptsBeforePause == 1 ? 'Wrong PIN. {n} try left.' : 'Wrong PIN. {n} tries left.',
                      {'n': attemptsBeforePause},
                    ),
            );
          case PinLockedOut(:final remaining):
            setState(() => _error = context.tr('Too many wrong attempts. Try again in {time}.',
                {'time': formatPause(context, Duration(seconds: remaining.inSeconds + 1))}));
        }
      case _Step.enterNew:
        if (_isTooSimple(pin)) {
          setState(() => _error = context.tr('That PIN is too easy to guess. Avoid repeated or sequential digits.'));
          return;
        }
        setState(() {
          _firstEntry = pin;
          _step = _Step.confirmNew;
          _error = null;
        });
      case _Step.confirmNew:
        if (pin != _firstEntry) {
          setState(() {
            _firstEntry = null;
            _step = _Step.enterNew;
            _error = context.tr('The PINs did not match. Please start again.');
          });
          return;
        }
        await _lock.setPin(pin);
        if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 40, color: AppColors.primary),
                const SizedBox(height: AppSpacing.md),
                Text(_prompt, style: text.titleMedium, textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  height: 44,
                  child: Text(
                    _error ??
                        (_step == _Step.enterNew && widget.mode == PinSetupMode.create
                            ? context.tr('You will need it every time you open the app.')
                            : ''),
                    textAlign: TextAlign.center,
                    style: text.bodySmall?.copyWith(color: _error != null ? AppColors.danger : null),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                PinPad(
                  // A new key per step so a half-typed PIN never carries over.
                  key: ValueKey(_step),
                  length: AppLockService.pinLength,
                  hasError: _error != null,
                  onCompleted: _onPin,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rejects the most commonly guessed PINs: all one digit, or straight runs.
bool _isTooSimple(String pin) {
  if (pin.split('').toSet().length == 1) return true;
  const up = '0123456789', down = '9876543210';
  return up.contains(pin) || down.contains(pin);
}
