import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The full-width white outlined button (feature 003 theme-tokens.md §7
/// "SecondaryButton"): `surface` fill, a 1 dp `border` outline, radius `md`,
/// `buttonSecondary` text, `sheetButtonHeight` tall. "End session" in
/// `question_end_session.png`, under a [PrimaryButton] of the same height.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    // As in PrimaryButton: a ButtonStyle text style replaces the inherited
    // one, so carry over the family Material buttons use.
    final themed = Theme.of(context).textTheme.labelLarge;
    final textStyle = AppTextStyles.buttonSecondary.copyWith(
      fontFamily: themed?.fontFamily,
      fontFamilyFallback: themed?.fontFamilyFallback,
    );
    return SizedBox(
      width: double.infinity,
      height: AppSizes.sheetButtonHeight,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppTextStyles.buttonSecondary.color,
          textStyle: textStyle,
          side: const BorderSide(
            color: AppColors.border,
            width: AppSizes.cardBorderWidth,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          padding: EdgeInsets.zero,
        ),
        child: Text(label),
      ),
    );
  }
}
