import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'primary_button.dart';
import 'secondary_button.dart';

/// Asks "End this session?" (FR-034, `question_end_session.png`) and
/// completes with `true` for "End session", or `false` for "Keep
/// practicing", a drag down, a tap outside or the system back.
///
/// A modal bottom sheet on the **root** navigator, over the `scrim`, like
/// the coming-soon sheet: sheets are not routes of the router, so the route
/// table is unchanged (research R-13). The caller pauses the session while
/// it is open.
Future<bool> showEndSessionSheet(BuildContext context) async {
  final end = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    barrierColor: AppColors.scrim,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgTop),
    builder: (context) => const _EndSessionSheet(),
  );
  return end ?? false;
}

/// The sheet's content (theme-tokens.md §7 "End-session sheet"): the grab
/// handle, the title, the line, then the two buttons, with padding `lg` at
/// the sides, `sm` above the handle and `xl` below the buttons
/// (`question_end_session.png`).
class _EndSessionSheet extends StatelessWidget {
  const _EndSessionSheet();

  @override
  Widget build(BuildContext context) {
    void close({required bool end}) => Navigator.of(context).pop(end);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: SizedBox(
                width: AppSizes.sheetHandleWidth,
                height: AppSizes.sheetHandleHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.sheetHandle,
                    borderRadius: AppRadius.fullAll,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('End this session?', style: AppTextStyles.cardTitle),
            // Measured: title cap → line cap 40 px (33 dp); `md` puts every
            // line of the sheet within 2 dp of the mockup.
            const SizedBox(height: AppSpacing.md),
            const Text(
              "Leaving now discards this session's progress.",
              style: AppTextStyles.sheetBody,
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Keep practicing',
              height: AppSizes.sheetButtonHeight,
              onPressed: () => close(end: false),
            ),
            const SizedBox(height: AppSpacing.xs),
            SecondaryButton(
              label: 'End session',
              onPressed: () => close(end: true),
            ),
          ],
        ),
      ),
    );
  }
}
