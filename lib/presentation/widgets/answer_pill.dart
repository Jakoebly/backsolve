import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The grey pill at the right end of the answer row naming the session's
/// answer mode, "Exact" or "Estimation" (FR-011, `question_fixed.png`).
class AnswerModePill extends StatelessWidget {
  const AnswerModePill(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return _Pill(
      height: AppSizes.modePillHeight,
      color: AppColors.modePill,
      child: Text(label, style: AppTextStyles.modePill),
    );
  }
}

/// The verdict pill that replaces the mode pill during feedback (FR-017):
/// a teal "✓ Correct" or a red "✕ Incorrect" (`question_correct.png`,
/// `question_incorrect.png`).
class ResultPill extends StatelessWidget {
  const ResultPill.correct({super.key}) : correct = true;
  const ResultPill.incorrect({super.key}) : correct = false;

  final bool correct;

  @override
  Widget build(BuildContext context) {
    return _Pill(
      height: AppSizes.resultPillHeight,
      color: correct ? AppColors.primary : AppColors.incorrect,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            correct ? Icons.check_rounded : Icons.close_rounded,
            size: AppSizes.iconPill,
            color: AppColors.onPrimary,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            correct ? 'Correct' : 'Incorrect',
            style: AppTextStyles.resultPill,
          ),
        ],
      ),
    );
  }
}

/// A `sm`-rounded pill of [height], [color] fill, with [child] centred.
class _Pill extends StatelessWidget {
  const _Pill({required this.height, required this.color, required this.child});

  final double height;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, borderRadius: AppRadius.smAll),
      child: child,
    );
  }
}
