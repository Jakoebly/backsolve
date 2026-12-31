import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L1, row 2: "What is {b} as a percentage of {a}?"
///
/// a: 20, 40, 60, 80, 100, 200, 400 or 800 · b: 10, 20, 25, 40, 50 or 75 % of a
/// (whole numbers only) · answer b / a × 100 · unit %.
/// Example: What is 30 as a percentage of 40? → 75 %.
const whatPercentEasyTemplate = QuestionTemplate(
  id: 'percentages.what_percent_easy',
  level: DifficultyLevel.l1,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [20, 40, 60, 80, 100, 200, 400, 800]);
    final percent = pick(random, const [10, 20, 25, 40, 50, 75]);
    if (a * percent % 100 != 0) continue;
    final b = a * percent ~/ 100;
    return QuestionDraft(
      text:
          'What is ${groupThousands(b)} as a percentage of '
          '${groupThousands(a)}?',
      answer: percent.toDouble(),
      unit: '%',
    );
  }
}
