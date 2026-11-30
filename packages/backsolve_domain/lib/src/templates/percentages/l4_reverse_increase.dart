import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L4, row 1: "After a {a}% increase, the price is ${b}. What
/// was it before?"
///
/// a: 5, 8, 10, 12, 15, 20, 25, 30, 40, 50 or 60 · b: an original price of
/// 60 to 980 (steps of 20) raised by a % (whole numbers only) · answer the
/// original, b / (1 + a/100) · no unit.
/// Example: After a 25% increase, the price is $150. … → 120.
const reverseIncreaseTemplate = QuestionTemplate(
  id: 'percentages.reverse_increase',
  level: DifficultyLevel.l4,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [5, 8, 10, 12, 15, 20, 25, 30, 40, 50, 60]);
    final original = pickOf(random, from: 60, to: 980, step: 20);
    if (original * (100 + a) % 100 != 0) continue;
    final b = original * (100 + a) ~/ 100;
    return QuestionDraft(
      text:
          'After a $a% increase, the price is \$${groupThousands(b)}. '
          'What was it before?',
      answer: original.toDouble(),
    );
  }
}
