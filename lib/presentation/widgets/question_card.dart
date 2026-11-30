import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_card.dart';

/// The question (FR-010, feature 003 theme-tokens.md §7 "Question card"):
/// "LEVEL n" in `levelLabel`, then the question text in `questionText`. The
/// card grows with its text.
///
/// The text's 1.3 line height spaces its lines only: no extra leading above
/// the first line or below the last, which would make the card ≈ 8 dp
/// taller than in question_fixed.png.
class QuestionCard extends StatelessWidget {
  const QuestionCard({super.key, required this.levelLabel, required this.text});

  /// "LEVEL 4": the level the question on screen was drawn at.
  final String levelLabel;

  final String text;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(levelLabel, style: AppTextStyles.levelLabel),
          const SizedBox(height: AppSpacing.sm),
          Text(
            text,
            style: AppTextStyles.questionText,
            textHeightBehavior: const TextHeightBehavior(
              applyHeightToFirstAscent: false,
              applyHeightToLastDescent: false,
            ),
          ),
        ],
      ),
    );
  }
}
