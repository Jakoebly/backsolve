import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L5, row 1: "Revenue grew from ${a}M to ${b}M in 3 years. What
/// is the CAGR?" with a rounded end value.
///
/// a: 200, 400, 500, 800, 1,000, 1,200, 1,500 or 2,000 · b: a grown 4 to 30 % a
/// year for 3 years, rounded half-up to whole $M · redrawn when that rounding
/// moves the CAGR ((b / a)^(1/3) − 1) × 100 off the rate at one decimal, e.g.
/// $200M → $232M is 5.1 %, not 5 % · answer the whole rate · unit %.
/// Example: Revenue grew from $800M to $1,124M in 3 years. … → 12 %.
const cagrThreeYearsTemplate = QuestionTemplate(
  id: 'growth_cagr.cagr_three_years',
  level: DifficultyLevel.l5,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [200, 400, 500, 800, 1000, 1200, 1500, 2000]);
    final rate = pickOf(random, from: 4, to: 30);
    // a × (100 + rate)³ is b in millionths; round half-up to whole $M.
    final grown = a * (100 + rate) * (100 + rate) * (100 + rate);
    final b = (grown + 500000) ~/ 1000000;
    final raw = (pow(b / a, 1 / 3).toDouble() - 1) * 100;
    // Keep only end values whose CAGR still shows as the whole rate.
    if ((raw * 10).round() != rate * 10) continue;
    return QuestionDraft(
      text:
          'Revenue grew from \$${groupThousands(a)}M to '
          '\$${groupThousands(b)}M in 3 years. What is the CAGR?',
      answer: rate.toDouble(),
      unit: '%',
    );
  }
}
