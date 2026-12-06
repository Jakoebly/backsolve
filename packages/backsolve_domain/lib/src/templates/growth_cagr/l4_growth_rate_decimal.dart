import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L4, row 1: "Revenue grew from ${a}M to ${b}M. What is the
/// growth rate?" with one-decimal amounts. The mockup and golden question.
///
/// a: 1.0 to 9.9, steps of 0.1 · b: a + 0.1 to 2 × a, steps of 0.1 · both
/// drawn as whole tenths · answer (b − a) / a × 100, ties redrawn · unit %.
/// Example: Revenue grew from $4.2M to $5.6M. … → 33.3 %.
const growthRateDecimalTemplate = QuestionTemplate(
  id: 'growth_cagr.growth_rate_decimal',
  level: DifficultyLevel.l4,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final aTenths = pickOf(random, from: 10, to: 99);
    final bTenths = pickOf(random, from: aTenths + 1, to: 2 * aTenths);
    final answer = (bTenths - aTenths) * 100 / aTenths;
    if (isRoundingTie(answer)) continue;
    return QuestionDraft(
      text:
          'Revenue grew from \$${formatMoney(aTenths / 10, decimals: 1)}M to '
          '\$${formatMoney(bTenths / 10, decimals: 1)}M. '
          'What is the growth rate?',
      answer: answer,
      unit: '%',
    );
  }
}
