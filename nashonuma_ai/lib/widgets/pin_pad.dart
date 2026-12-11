import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../l10n/translate.dart';

/// PIN entry: a row of dots and an on-screen number pad.
///
/// Calls [onCompleted] once [length] digits are entered, then clears itself.
/// The system keyboard is not used, so PINs are never learned by keyboard apps.
class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.length,
    required this.onCompleted,
    this.enabled = true,
    this.hasError = false,
  });

  final int length;
  final Future<void> Function(String pin) onCompleted;
  final bool enabled;

  /// Shows the dots in the error colour.
  final bool hasError;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';
  bool _busy = false;

  bool get _active => widget.enabled && !_busy;

  Future<void> _add(String digit) async {
    if (!_active || _pin.length >= widget.length) return;
    HapticFeedback.selectionClick();
    setState(() => _pin += digit);
    if (_pin.length == widget.length) {
      setState(() => _busy = true);
      try {
        await widget.onCompleted(_pin);
      } finally {
        if (mounted) {
          setState(() {
            _pin = '';
            _busy = false;
          });
        }
      }
    }
  }

  void _backspace() {
    if (!_active || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final dotColor = widget.hasError ? AppColors.danger : AppColors.primary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: context.tr('{entered} of {total} digits entered', {'entered': _pin.length, 'total': widget.length}),
          excludeSemantics: true,
          child: SizedBox(
            height: 24,
            child: _busy
                ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < widget.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _pin.length ? dotColor : Colors.transparent,
                            border: Border.all(
                              color: widget.hasError ? AppColors.danger : AppColors.border,
                              width: 2,
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['', '0', '<'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final key in row)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    child: switch (key) {
                      '' => const SizedBox.square(dimension: _Key.size),
                      '<' => SizedBox.square(
                        dimension: _Key.size,
                        child: IconButton(
                          tooltip: context.tr('Delete digit'),
                          onPressed: _active ? _backspace : null,
                          icon: const Icon(Icons.backspace_outlined),
                        ),
                      ),
                      _ => _Key(digit: key, onTap: _active ? () => _add(key) : null),
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.digit, required this.onTap});

  static const double size = 64;

  final String digit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: onTap == null ? AppColors.surfaceMuted.withValues(alpha: 0.5) : AppColors.surfaceMuted,
    shape: const CircleBorder(),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Text(
            digit,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: onTap == null ? AppColors.textMuted : AppColors.textPrimary),
          ),
        ),
      ),
    ),
  );
}
