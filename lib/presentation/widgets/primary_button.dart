import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The full-width teal button (feature 001 theme-tokens.md §6 "Start
/// button", feature 003 §7): `primary` fill, radius `md`, `button` text
/// style. While pressed it fills with `primaryPressed` (Submit in
/// `question_submit_pressed.png`); with [onPressed] `null` it fills with the
/// sampled `primaryDisabled` (`question_empty.png`). No ink overlay: the
/// fill itself is the pressed state.
///
/// Used for Start Session, Submit / Next question / Finish, Got it, Keep
/// practicing and Back to Home, so they all look and press alike.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = AppSizes.startButtonHeight,
  });

  final String label;
  final VoidCallback? onPressed;

  /// The button's height; `sheetButtonHeight` inside the end-session sheet.
  final double height;

  static Color _fill(Set<WidgetState> states) {
    if (states.contains(WidgetState.disabled)) return AppColors.primaryDisabled;
    if (states.contains(WidgetState.pressed)) return AppColors.primaryPressed;
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    // A ButtonStyle text style replaces the inherited one rather than
    // merging with it, so the label would lose the theme's font family that
    // every other text inherits. Give it the family Material buttons use
    // (Roboto on Android, the system font on iOS): the same font on a
    // device, and the loaded Roboto in real-font goldens.
    final themed = Theme.of(context).textTheme.labelLarge;
    final textStyle = AppTextStyles.button.copyWith(
      fontFamily: themed?.fontFamily,
      fontFamilyFallback: themed?.fontFamilyFallback,
    );
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        onPressed: onPressed,
        style:
            FilledButton.styleFrom(
              foregroundColor: AppColors.onPrimary,
              disabledForegroundColor: AppColors.onPrimary,
              textStyle: textStyle,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.mdAll,
              ),
              padding: EdgeInsets.zero,
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith(_fill),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            ),
        child: Text(label),
      ),
    );
  }
}
