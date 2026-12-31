import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L3, row 1: "Revenue is ${a}M and the target is ${b}M. What
/// growth rate is needed to meet the target?"
///
/// a: 20 to 99 · b: a + 1 to 1.5 × a, at most 99 · answer (b − a) / a × 100,
/// ties redrawn · unit %.
/// Example: Revenue is $64M and the target is $72M. … → 12.5 %.
const growthNeededTemplate = QuestionTemplate(
  id: 'growth_cagr.growth_needed',
  level: DifficultyLevel.l3,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pickOf(random, from: 20, to: 99);
    // b ≤ 1.5 × a, i.e. 2 × b ≤ 3 × a, and b ≤ 99.
    final highest = min(3 * a ~/ 2, 99);
    // a = 99 leaves no b above it within $99M.
    if (highest <= a) continue;
    final b = pickOf(random, from: a + 1, to: highest);
    final answer = (b - a) * 100 / a;
    if (isRoundingTie(answer)) continue;
    return QuestionDraft(
      text:
          'Revenue is \$${a}M and the target is \$${b}M. '
          'What growth rate is needed to meet the target?',
      answer: answer,
      unit: '%',
    );
  }
}
