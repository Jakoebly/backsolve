import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L4, row 2: "Fixed costs are ${a}M and the contribution
/// margin is {b}%. What is the breakeven revenue?"
///
/// a: 1 to 99 · b: 20, 25, 30, 40, 50, 60, 75 or 80 · answer a / (b/100), ties
/// such as 1 / 0.8 = 1.25 redrawn · unit $M.
/// Example: Fixed costs are $12M and the contribution margin is 40%. … → 30 $M.
const breakevenRevenueTemplate = QuestionTemplate(
  id: 'margins_breakeven.breakeven_revenue',
  level: DifficultyLevel.l4,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pickOf(random, from: 1, to: 99);
    final b = pick(random, const [20, 25, 30, 40, 50, 60, 75, 80]);
    final answer = a * 100 / b;
    if (isRoundingTie(answer)) continue;
    return QuestionDraft(
      text:
          'Fixed costs are \$${a}M and the contribution margin is $b%. '
          'What is the breakeven revenue?',
      answer: answer,
      unit: r'$M',
    );
  }
}
