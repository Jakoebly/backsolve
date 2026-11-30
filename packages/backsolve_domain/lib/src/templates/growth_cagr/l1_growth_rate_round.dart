import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L1, row 1: "Revenue grew from ${a}M to ${b}M. What is the
/// growth rate?" with round rates.
///
/// a: 10, 20, 30, 40, 50, 60, 80, 100, 200, 400 or 500 · b: a raised by 5,
/// 10, 20, 25, 50 or 100 % (whole numbers only) · answer (b − a) / a × 100,
/// the drawn rate · unit %.
/// Example: Revenue grew from $40M to $50M. … → 25 %.
const growthRateRoundTemplate = QuestionTemplate(
  id: 'growth_cagr.growth_rate_round',
  level: DifficultyLevel.l1,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [
      10, 20, 30, 40, 50, 60, 80, 100, 200, 400, 500, //
    ]);
    final rate = pick(random, const [5, 10, 20, 25, 50, 100]);
    if (a * (100 + rate) % 100 != 0) continue;
    final b = a * (100 + rate) ~/ 100;
    return QuestionDraft(
      text:
          'Revenue grew from \$${groupThousands(a)}M to '
          '\$${groupThousands(b)}M. What is the growth rate?',
      answer: rate.toDouble(),
      unit: '%',
    );
  }
}
