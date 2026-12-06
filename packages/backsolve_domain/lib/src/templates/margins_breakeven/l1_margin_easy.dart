import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L1, row 2: "Revenue is ${a}M and profit is ${b}M.
/// What is the profit margin?"
///
/// a: 20, 40, 50, 80, 100, 200, 400 or 500 · b: 5, 10, 20, 25, 40 or 50 %
/// of a (whole numbers only) · answer b / a × 100, the drawn rate · unit %.
/// Example: Revenue is $40M and profit is $10M. … → 25 %.
const marginEasyTemplate = QuestionTemplate(
  id: 'margins_breakeven.margin_easy',
  level: DifficultyLevel.l1,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [20, 40, 50, 80, 100, 200, 400, 500]);
    final rate = pick(random, const [5, 10, 20, 25, 40, 50]);
    if (a * rate % 100 != 0) continue;
    final b = a * rate ~/ 100;
    return QuestionDraft(
      text:
          'Revenue is \$${groupThousands(a)}M and profit is '
          '\$${groupThousands(b)}M. What is the profit margin?',
      answer: rate.toDouble(),
      unit: '%',
    );
  }
}
