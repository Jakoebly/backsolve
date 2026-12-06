import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L4, row 2: "Market share rose from {a}% to {b}%. By what
/// percentage did it grow?" (percent change, not percentage points).
///
/// a: 4, 5, 8, 10, 12, 15, 16, 20, 24, 25, 30 or 40 · b: a + 1 to a + 15 ·
/// answer (b − a) / a × 100, ties redrawn · unit %.
/// Example: Market share rose from 12% to 15%. … → 25 %.
const pointsVsPercentTemplate = QuestionTemplate(
  id: 'percentages.points_vs_percent',
  level: DifficultyLevel.l4,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [4, 5, 8, 10, 12, 15, 16, 20, 24, 25, 30, 40]);
    final b = pickOf(random, from: a + 1, to: a + 15);
    final answer = (b - a) * 100 / a;
    if (isRoundingTie(answer)) continue;
    return QuestionDraft(
      text:
          'Market share rose from $a% to $b%. '
          'By what percentage did it grow?',
      answer: answer,
      unit: '%',
    );
  }
}
