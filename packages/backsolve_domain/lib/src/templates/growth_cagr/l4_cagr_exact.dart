import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L4, row 2: "Revenue grew from ${a}M to ${b}M over {c}
/// years. What is the CAGR?" with an exact whole rate.
///
/// c: 2 or 3 · a: 100 to 900 in steps of 100 (2 years), or 1,000 to 5,000
/// in steps of 1,000 (3 years) · b: a grown for c years at a whole rate
/// (10 to 100 % in steps of 10 for 2 years; 10 to 50 % in steps of 10 for
/// 3 years), computed in integers · answer that rate · unit %.
/// Example: Revenue grew from $300M to $507M over 2 years. … → 30 %.
const cagrExactTemplate = QuestionTemplate(
  id: 'growth_cagr.cagr_exact',
  level: DifficultyLevel.l4,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final c = pick(random, const [2, 3]);
    final int a;
    final int rate;
    if (c == 2) {
      a = pickOf(random, from: 100, to: 900, step: 100);
      rate = pickOf(random, from: 10, to: 100, step: 10);
    } else {
      a = pickOf(random, from: 1000, to: 5000, step: 1000);
      rate = pickOf(random, from: 10, to: 50, step: 10);
    }
    // b = a × (100 + rate)^c / 100^c, in integers.
    var grown = a;
    var scale = 1;
    for (var year = 0; year < c; year++) {
      grown *= 100 + rate;
      scale *= 100;
    }
    // Whole $M only; always true on these grids.
    if (grown % scale != 0) continue;
    final b = grown ~/ scale;
    return QuestionDraft(
      text:
          'Revenue grew from \$${groupThousands(a)}M to '
          '\$${groupThousands(b)}M over $c years. What is the CAGR?',
      answer: rate.toDouble(),
      unit: '%',
    );
  }
}
