import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L2, row 2: "Fixed costs are ${a}K and each unit
/// contributes ${b}. How many units are needed to break even?"
///
/// a: 10 to 500, steps of 10 · b: 5, 10, 20, 25 or 50 · answer a × 1,000 / b
/// (always whole on this grid) · unit units.
/// Example: Fixed costs are $60K and each unit contributes $20. … → 3,000
/// units.
const breakevenUnitsEasyTemplate = QuestionTemplate(
  id: 'margins_breakeven.breakeven_units_easy',
  level: DifficultyLevel.l2,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pickOf(random, from: 10, to: 500, step: 10);
    final b = pick(random, const [5, 10, 20, 25, 50]);
    if (a * 1000 % b != 0) continue;
    return QuestionDraft(
      text:
          'Fixed costs are \$${groupThousands(a)}K and each unit contributes '
          '\$$b. How many units are needed to break even?',
      answer: (a * 1000 ~/ b).toDouble(),
      unit: 'units',
    );
  }
}
