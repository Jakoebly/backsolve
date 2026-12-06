import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L2, row 1: "What is {a}% of {b}?" with a multiple-of-5 rate.
///
/// a: 5, 15, 30, 35, 40, 45, 60, 65, 70, 80, 85, 90 or 95 · b: 60 to 1,980,
/// steps of 20 · answer a × b / 100 (always whole) · no unit.
/// Example: What is 35% of 1,240? → 434.
const percentOfFivesTemplate = QuestionTemplate(
  id: 'percentages.percent_of_fives',
  level: DifficultyLevel.l2,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  final a = pick(random, const [
    5, 15, 30, 35, 40, 45, 60, 65, 70, 80, 85, 90, 95, //
  ]);
  final b = pickOf(random, from: 60, to: 1980, step: 20);
  return QuestionDraft(
    text: 'What is $a% of ${groupThousands(b)}?',
    answer: a * b / 100,
  );
}
