import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L3, row 1: "What is {a}% of {b}?" with any rate.
///
/// a: 11 to 89, not a multiple of 5 · b: 110 to 990, steps of 10 · answer
/// a × b / 100, in tenths (never a tie) · no unit.
/// Example: What is 37% of 840? → 310.8.
const percentOfAnyTemplate = QuestionTemplate(
  id: 'percentages.percent_of_any',
  level: DifficultyLevel.l3,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pickOf(random, from: 11, to: 89);
    if (a % 5 == 0) continue;
    final b = pickOf(random, from: 110, to: 990, step: 10);
    // a × b / 100 = a × (b / 10) tenths.
    final tenths = a * (b ~/ 10);
    return QuestionDraft(
      text: 'What is $a% of ${groupThousands(b)}?',
      answer: tenths / 10,
    );
  }
}
