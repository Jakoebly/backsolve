import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L1, row 1: "Revenue is ${a}M and the profit margin is
/// {b}%. What is the profit?"
///
/// a: 20 to 980, steps of 20 · b: 10, 20, 25 or 50 · answer a × b / 100 (always
/// whole on this grid) · unit $M.
/// Example: Revenue is $80M and the profit margin is 25%. … → 20 $M.
const profitFromMarginTemplate = QuestionTemplate(
  id: 'margins_breakeven.profit_from_margin',
  level: DifficultyLevel.l1,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pickOf(random, from: 20, to: 980, step: 20);
    final b = pick(random, const [10, 20, 25, 50]);
    if (a * b % 100 != 0) continue;
    return QuestionDraft(
      text:
          'Revenue is \$${groupThousands(a)}M and the profit margin is $b%. '
          'What is the profit?',
      answer: (a * b ~/ 100).toDouble(),
      unit: r'$M',
    );
  }
}
