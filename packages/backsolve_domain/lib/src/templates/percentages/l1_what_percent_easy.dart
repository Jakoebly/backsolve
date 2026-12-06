import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L1, row 2: "What percent of {a} is {b}?"
///
/// a: 20, 40, 60, 80, 100, 200, 400 or 800 · b: 10, 20, 25, 40, 50 or 75 %
/// of a (whole numbers only) · answer b / a × 100 · unit %.
/// Example: What percent of 40 is 30? → 75 %.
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
      text: 'What percent of ${groupThousands(a)} is ${groupThousands(b)}?',
      answer: percent.toDouble(),
      unit: '%',
    );
  }
}
