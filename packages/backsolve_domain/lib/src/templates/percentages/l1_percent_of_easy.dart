import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L1, row 1: "What is {a}% of {b}?" with an easy rate.
///
/// a: 10, 20, 25 or 50 · b: 40 to 960, steps of 20 · answer a × b / 100
/// (always whole) · no unit. Example: What is 25% of 360? → 90.
const percentOfEasyTemplate = QuestionTemplate(
  id: 'percentages.percent_of_easy',
  level: DifficultyLevel.l1,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  final a = pick(random, const [10, 20, 25, 50]);
  final b = pickOf(random, from: 40, to: 960, step: 20);
  return QuestionDraft(
    text: 'What is $a% of ${groupThousands(b)}?',
    answer: a * b / 100,
  );
}
