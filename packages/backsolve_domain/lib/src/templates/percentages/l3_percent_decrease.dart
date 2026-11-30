import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L3, row 2: "Costs fell from ${a}M to ${b}M. What is the
/// percentage decrease?"
///
/// a: 20 to 99 · b: 10 to a − 1, at most 40 % below a · answer
/// (a − b) / a × 100, ties redrawn · unit %.
/// Example: Costs fell from $45M to $38M. … → 15.6 %.
const percentDecreaseTemplate = QuestionTemplate(
  id: 'percentages.percent_decrease',
  level: DifficultyLevel.l3,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pickOf(random, from: 20, to: 99);
    // At most 40 % below a: b ≥ 0.6 × a, i.e. 10 × b ≥ 6 × a.
    final lowest = max(10, (6 * a + 9) ~/ 10);
    final b = pickOf(random, from: lowest, to: a - 1);
    final answer = (a - b) * 100 / a;
    if (isRoundingTie(answer)) continue;
    return QuestionDraft(
      text:
          'Costs fell from \$${a}M to \$${b}M. '
          'What is the percentage decrease?',
      answer: answer,
      unit: '%',
    );
  }
}
