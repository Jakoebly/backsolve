import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L4, row 1: "A price rises {a}% to ${b}. What was its value
/// before?"
///
/// a: 5, 8, 10, 12, 15, 20, 25, 30, 40, 50 or 60 · b: an original price of 60
/// to 980 (steps of 20) raised by a % (whole numbers only) · answer the
/// original, b / (1 + a/100) · unit $.
/// Example: A price rises 25% to $150. … → 120 $.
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
          'A price rises $a% to \$${groupThousands(b)}. '
          'What was its value before?',
      answer: original.toDouble(),
      unit: r'$',
    );
  }
}
