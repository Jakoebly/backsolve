import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L5, row 2: "Price is ${a} and variable cost is ${b}
/// per unit. Fixed costs are ${c}K. How many units are needed for a profit
/// margin of {d}%?"
///
/// a: 20 to 100, steps of 10 · d: 10, 20, 25, 30 or 40 (whole-dollar profit
/// per unit only) · b: a less the profit per unit, less 4, 5, 8, 10, 20 or 25
/// that covers the fixed costs, at least 5 · c: 20 to 200, steps of 10 · only
/// whole answers · answer c × 1,000 / (a − b − a × d / 100) · unit units.
/// Example: Price is $50 and variable cost is $30 per unit. Fixed costs are
/// $80K. How many units are needed for a profit margin of 20%? → 8,000 units.
const unitsForMarginTemplate = QuestionTemplate(
  id: 'margins_breakeven.units_for_margin',
  level: DifficultyLevel.l5,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pickOf(random, from: 20, to: 100, step: 10);
    final d = pick(random, const [10, 20, 25, 30, 40]);
    if (a * d % 100 != 0) continue;
    // What each unit leaves for the fixed costs after its share of profit.
    final cover = pick(random, const [4, 5, 8, 10, 20, 25]);
    final b = a - a * d ~/ 100 - cover;
    if (b < 5) continue;
    final c = pickOf(random, from: 20, to: 200, step: 10);
    if (c * 1000 % cover != 0) continue;
    return QuestionDraft(
      text:
          'Price is \$$a and variable cost is \$$b per unit. '
          'Fixed costs are \$${c}K. '
          'How many units are needed for a profit margin of $d%?',
      answer: (c * 1000 ~/ cover).toDouble(),
      unit: 'units',
    );
  }
}
