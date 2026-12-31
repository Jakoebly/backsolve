import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L4, row 1: "A product costs ${a} to make. What price
/// gives a gross margin of {b}%?"
///
/// b: 20, 25, 40, 50, 60, 75 or 80 · a: a price of 10 to 500 less b % (whole
/// numbers only) · answer the price, a / (1 − b/100) · unit $.
/// Example: A product costs $30 to make. What price gives a gross margin of
/// 40%? → 50 $.
const priceForMarginTemplate = QuestionTemplate(
  id: 'margins_breakeven.price_for_margin',
  level: DifficultyLevel.l4,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final b = pick(random, const [20, 25, 40, 50, 60, 75, 80]);
    final price = pickOf(random, from: 10, to: 500);
    if (price * (100 - b) % 100 != 0) continue;
    final a = price * (100 - b) ~/ 100;
    return QuestionDraft(
      text:
          'A product costs \$${groupThousands(a)} to make. '
          'What price gives a gross margin of $b%?',
      answer: price.toDouble(),
      unit: r'$',
    );
  }
}
