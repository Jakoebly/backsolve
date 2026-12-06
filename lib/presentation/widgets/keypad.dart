import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The answer keypad (FR-012; feature 003 theme-tokens.md §7 "Keypad key"):
/// twelve keys in a 3 × 4 grid in [KeypadKey] order, 1 2 3 / 4 5 6 / 7 8 9 /
/// . 0 ⌫, with `xs` gaps both ways.
///
/// The keypad fills the height it is given; each key is at least
/// `keypadKeyMinHeight` tall, which is also its intrinsic height, so a
/// scroll-if-short page knows the keypad's minimum. During feedback
/// ([enabled] false) the whole keypad is drawn at `AppOpacity.disabled` and
/// ignores taps.
class Keypad extends StatelessWidget {
  const Keypad({super.key, required this.enabled, required this.onKey});

  final bool enabled;
  final ValueChanged<KeypadKey> onKey;

  static const int _columns = 3;

  @override
  Widget build(BuildContext context) {
    const keys = KeypadKey.values;
    final rows = keys.length ~/ _columns;
    // The same tree in both states: only the opacity and the pointer
    // switch change, so nothing is rebuilt from scratch.
    return IgnorePointer(
      ignoring: !enabled,
      child: Opacity(
        opacity: enabled ? 1 : AppOpacity.disabled,
        child: Column(
          spacing: AppSpacing.xs,
          children: [
            for (var row = 0; row < rows; row++)
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xs,
                  children: [
                    for (var col = 0; col < _columns; col++)
                      Expanded(
                        child: _Key(
                          keypadKey: keys[row * _columns + col],
                          enabled: enabled,
                          onKey: onKey,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.keypadKey,
    required this.enabled,
    required this.onKey,
  });

  final KeypadKey keypadKey;
  final bool enabled;
  final ValueChanged<KeypadKey> onKey;

  @override
  Widget build(BuildContext context) {
    final isBackspace = keypadKey == KeypadKey.backspace;
    final label = isBackspace
        ? const Icon(
            Icons.backspace_outlined,
            size: AppSizes.iconKeypad,
            color: AppColors.textSecondary,
          )
        : Text(
            keypadKey.digit?.toString() ?? '.',
            style: AppTextStyles.keypadDigit,
          );
    return Semantics(
      button: true,
      enabled: enabled,
      label: isBackspace ? 'Backspace' : null,
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.keyAll,
          side: BorderSide(
            color: AppColors.border,
            width: AppSizes.cardBorderWidth,
          ),
        ),
        child: InkWell(
          borderRadius: AppRadius.keyAll,
          onTap: () => onKey(keypadKey),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.keypadKeyMinHeight,
            ),
            child: Center(child: label),
          ),
        ),
      ),
    );
  }
}
