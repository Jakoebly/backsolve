import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L5, row 2: "Price ${a}, variable cost ${b}, fixed
/// costs ${c}K. How many units for a ${d}K profit?"
///
/// a − b (contribution per unit): 5, 8, 10, 12, 15, 20 or 25 · a:
/// contribution + 10 to 95, steps of 5 · c: 20 to 200, steps of 10 · d: 10
/// to 100, steps of 10 · only whole answers · answer
/// (c + d) × 1,000 / (a − b) · unit units.
/// Example: Price $50, variable cost $30, fixed costs $80K. How many units
/// for a $40K profit? → 6,000 units.
const unitsForProfitTemplate = QuestionTemplate(
  id: 'margins_breakeven.units_for_profit',
  level: DifficultyLevel.l5,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final contribution = pick(random, const [5, 8, 10, 12, 15, 20, 25]);
    final a = pickOf(random, from: contribution + 10, to: 95, step: 5);
    final b = a - contribution;
    final c = pickOf(random, from: 20, to: 200, step: 10);
    final d = pickOf(random, from: 10, to: 100, step: 10);
    final target = (c + d) * 1000;
    if (target % contribution != 0) continue;
    return QuestionDraft(
      text:
          'Price \$$a, variable cost \$$b, fixed costs \$${c}K. '
          'How many units for a \$${d}K profit?',
      answer: (target ~/ contribution).toDouble(),
      unit: 'units',
    );
  }
}
