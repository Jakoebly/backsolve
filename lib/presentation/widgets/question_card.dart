import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_card.dart';

/// The question (FR-010, feature 003 theme-tokens.md §7 "Question card"):
/// "LEVEL n" in `levelLabel`, then the question text in `questionText`. The
/// card is always as tall as the longest question needs, so the answer row
/// and the keypad below it stay in place from question to question. A shorter
/// question is centred vertically in the room below the level.
///
/// The text's 1.3 line height spaces its lines only: no extra leading above
/// the first line or below the last, which would make the card ≈ 8 dp
/// taller than in question_fixed.png.
class QuestionCard extends StatelessWidget {
  const QuestionCard({super.key, required this.levelLabel, required this.text});

  /// "LEVEL 4": the level the question on screen was drawn at.
  final String levelLabel;

  final String text;

  /// The question that needs the most lines of all templates. It is laid
  /// out invisibly behind [text] to reserve its height, which stays right
  /// for any screen width and text size.
  static const String tallestText =
      r'Price is $50 and variable cost is $30 per unit. Fixed costs are '
      r'$180K. How many units are needed for a profit margin of 20%?';

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(levelLabel, style: AppTextStyles.levelLabel),
          const SizedBox(height: AppSpacing.sm),
          Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              Visibility.maintain(
                visible: false,
                child: _question(tallestText),
              ),
              _question(text),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _question(String text) => Text(
    text,
    style: AppTextStyles.questionText,
    textHeightBehavior: const TextHeightBehavior(
      applyHeightToFirstAscent: false,
      applyHeightToLastDescent: false,
    ),
  );
}
