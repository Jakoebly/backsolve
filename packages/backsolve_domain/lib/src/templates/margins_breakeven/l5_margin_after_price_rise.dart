import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L5, row 1: "The profit margin is {a}%. The price rises
/// {b}% and costs stay the same. What is the new margin?"
///
/// a: 5 to 40, steps of 5 · b: 5, 10, 15, 20 or 25 · answer (1 − (1 − a/100) /
/// (1 + b/100)) × 100, ties redrawn · unit %.
/// Example: The profit margin is 20%. The price rises 25% and costs stay the
/// same. … → 36 %.
const marginAfterPriceRiseTemplate = QuestionTemplate(
  id: 'margins_breakeven.margin_after_price_rise',
  level: DifficultyLevel.l5,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pickOf(random, from: 5, to: 40, step: 5);
    final b = pick(random, const [5, 10, 15, 20, 25]);
    // (1 − (100 − a)/(100 + b)) × 100 = 100 × (a + b) / (100 + b): one
    // integer division, so the tie check sees the exact value.
    final answer = 100 * (a + b) / (100 + b);
    if (isRoundingTie(answer)) continue;
    return QuestionDraft(
      text:
          'The profit margin is $a%. '
          'The price rises $b% and costs stay the same. '
          'What is the new margin?',
      answer: answer,
      unit: '%',
    );
  }
}
