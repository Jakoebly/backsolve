import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The full-width teal button (feature 001 theme-tokens.md §6 "Start
/// button", feature 003 §7): `primary` fill, radius `md`, `button` text
/// style. While pressed it fills with `primaryPressed` (Submit in
/// `question_submit_pressed.png`); with [onPressed] `null` it fills with the
/// sampled `primaryDisabled` (`question_empty.png`). No ink overlay: the
/// fill itself is the pressed state.
///
/// Used for Start session, Submit / Next question / Finish, Got it, Keep
/// practicing and Back to Home, so they all look and press alike.
///
/// With a [countdown], a `primaryCountdown` fill grows from the left edge
/// as it runs from 0 to 1, under the label and clipped to the rounded
/// shape: the auto-advance bar of "Next question".
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = AppSizes.startButtonHeight,
    this.countdown,
  });

  final String label;
  final VoidCallback? onPressed;

  /// The button's height; `sheetButtonHeight` inside the end-session sheet.
  final double height;

  /// The elapsed share of a countdown, 0–1, drawn as the fill; `null` for
  /// none. Only the fill repaints as it moves.
  final Animation<double>? countdown;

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
    final countdown = this.countdown;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        onPressed: onPressed,
        // Clips the countdown fill to the rounded shape. FilledButton passes
        // Clip.none itself, which overrides the clip a background builder
        // would otherwise get, and the fill's left end came out square.
        clipBehavior: countdown == null ? Clip.none : Clip.antiAlias,
        style:
            FilledButton.styleFrom(
              foregroundColor: AppColors.onPrimary,
              disabledForegroundColor: AppColors.onPrimary,
              textStyle: textStyle,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.mdAll,
              ),
              padding: EdgeInsets.zero,
              backgroundBuilder: countdown == null
                  ? null
                  : (context, states, child) => CustomPaint(
                      painter: _CountdownFillPainter(countdown),
                      child: child,
                    ),
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith(_fill),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            ),
        child: Text(label),
      ),
    );
  }
}

/// Paints the elapsed share of [progress] from the left edge, under the
/// label; repaints (without relayout) whenever [progress] moves.
class _CountdownFillPainter extends CustomPainter {
  _CountdownFillPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final share = progress.value.clamp(0.0, 1.0);
    if (share == 0) return;
    canvas.drawRect(
      Offset.zero & Size(size.width * share, size.height),
      Paint()..color = AppColors.primaryCountdown,
    );
  }

  @override
  bool shouldRepaint(_CountdownFillPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
