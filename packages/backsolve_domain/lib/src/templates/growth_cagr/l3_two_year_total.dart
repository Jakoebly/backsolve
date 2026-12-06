import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L3, row 2: "Sales grow {a}% a year for two years. What is
/// the total growth?"
///
/// a: 2 to 60, except 5, 15, 25, 35, 45 and 55 · answer
/// ((1 + a/100)² − 1) × 100 = 2a + a²/100, computed in hundredths as
/// 200a + a² · unit %.
/// Example: Sales grow 20% a year for two years. … → 44 %.
const twoYearTotalTemplate = QuestionTemplate(
  id: 'growth_cagr.two_year_total',
  level: DifficultyLevel.l3,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pickOf(random, from: 2, to: 60);
    // The excluded rates are exactly the ties: a² ends in 25 when a ends in
    // 5, which puts 2a + a²/100 on a half-tenth (e.g. 15 → 32.25).
    if (a % 10 == 5) continue;
    final hundredths = 200 * a + a * a;
    return QuestionDraft(
      text: 'Sales grow $a% a year for two years. What is the total growth?',
      answer: hundredths / 100,
      unit: '%',
    );
  }
}
