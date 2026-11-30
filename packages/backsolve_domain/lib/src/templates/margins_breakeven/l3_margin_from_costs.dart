import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L3, row 1: "Revenue is ${a}M and costs are ${b}M.
/// What is the profit margin?"
///
/// a: 20 to 99 · b: half of a (rounded up) to a − 1 · answer
/// (a − b) / a × 100, ties redrawn · unit %.
/// Example: Revenue is $80M and costs are $66M. … → 17.5 %.
const marginFromCostsTemplate = QuestionTemplate(
  id: 'margins_breakeven.margin_from_costs',
  level: DifficultyLevel.l3,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pickOf(random, from: 20, to: 99);
    final b = pickOf(random, from: (a + 1) ~/ 2, to: a - 1);
    final answer = (a - b) * 100 / a;
    if (isRoundingTie(answer)) continue;
    return QuestionDraft(
      text:
          'Revenue is \$${a}M and costs are \$${b}M. '
          'What is the profit margin?',
      answer: answer,
      unit: '%',
    );
  }
}
