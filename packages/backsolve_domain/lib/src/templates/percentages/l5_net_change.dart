import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L5, row 2: "A price rises {a}% and then falls {b}%. What is the
/// total percentage increase?"
///
/// a: 10, 20, 25, 30, 40, 50, 60, 75 or 80 · b: 5, 10, 15, 20, 25, 30 or 40 ·
/// only pairs that end in a net increase · answer ((1 + a/100) × (1 − b/100) −
/// 1) × 100, computed in integers as ((100 + a)(100 − b) − 10,000) / 100, ties
/// redrawn · unit %.
/// Example: A price rises 30% and then falls 15%. … → 10.5 %.
const netChangeTemplate = QuestionTemplate(
  id: 'percentages.net_change',
  level: DifficultyLevel.l5,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [10, 20, 25, 30, 40, 50, 60, 75, 80]);
    final b = pick(random, const [5, 10, 15, 20, 25, 30, 40]);
    final hundredths = (100 + a) * (100 - b) - 10000;
    if (hundredths <= 0) continue;
    final answer = hundredths / 100;
    if (isRoundingTie(answer)) continue;
    return QuestionDraft(
      text:
          'A price rises $a% and then falls $b%. '
          'What is the total percentage increase?',
      answer: answer,
      unit: '%',
    );
  }
}
