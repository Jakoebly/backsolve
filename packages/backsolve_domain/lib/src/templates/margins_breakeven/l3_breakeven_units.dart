import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L3, row 2: "Price ${a}, variable cost ${b}, fixed
/// costs ${c}K. How many units to break even?"
///
/// a − b (contribution per unit): 4, 5, 8, 10, 12, 15, 16, 20, 25 or 40 ·
/// a: contribution + 5 to 99 · c: chosen so the answer is 1,000 to 60,000 in
/// steps of 1,000 · answer c × 1,000 / (a − b) · unit units.
/// Example: Price $45, variable cost $30, fixed costs $150K. … →
/// 10,000 units.
const breakevenUnitsTemplate = QuestionTemplate(
  id: 'margins_breakeven.breakeven_units',
  level: DifficultyLevel.l3,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  final contribution = pick(random, const [
    4, 5, 8, 10, 12, 15, 16, 20, 25, 40, //
  ]);
  final a = pickOf(random, from: contribution + 5, to: 99);
  final b = a - contribution;
  final units = pickOf(random, from: 1000, to: 60000, step: 1000);
  // units is a multiple of 1,000, so c = units × contribution / 1,000 is whole.
  final c = units ~/ 1000 * contribution;
  return QuestionDraft(
    text:
        'Price \$$a, variable cost \$$b, fixed costs \$${groupThousands(c)}K. '
        'How many units to break even?',
    answer: units.toDouble(),
    unit: 'units',
  );
}
