import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L2, row 2: "Sales rose from ${a}K to ${b}K. What is the
/// percentage increase?"
///
/// a: 20, 40, 50, 80, 120, 150, 200, 250, 400, 500 or 800 · b: a raised by
/// 5, 10, 15, 20, 25, 30, 40, 50, 60, 75 or 100 % (whole numbers only) ·
/// answer (b − a) / a × 100, the drawn rate · unit %.
/// Example: Sales rose from $80K to $92K. … → 15 %.
const percentIncreaseRoundTemplate = QuestionTemplate(
  id: 'percentages.percent_increase_round',
  level: DifficultyLevel.l2,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [
      20, 40, 50, 80, 120, 150, 200, 250, 400, 500, 800, //
    ]);
    final percent = pick(random, const [
      5, 10, 15, 20, 25, 30, 40, 50, 60, 75, 100, //
    ]);
    if (a * (100 + percent) % 100 != 0) continue;
    final b = a * (100 + percent) ~/ 100;
    return QuestionDraft(
      text:
          'Sales rose from \$${groupThousands(a)}K to '
          '\$${groupThousands(b)}K. What is the percentage increase?',
      answer: percent.toDouble(),
      unit: '%',
    );
  }
}
