import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_card.dart';

/// The question (FR-010, feature 003 theme-tokens.md §7 "Question card"):
/// "LEVEL n" in `levelLabel`, then the question text in `questionText`. The
/// card grows with its text.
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
          Text(text, style: AppTextStyles.questionText),
        ],
      ),
    );
  }
}
