import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L5, row 1: "A product is discounted by {a}% and now costs ${b}.
/// What was the original price?"
///
/// a: 12, 15, 18, 22, 28, 35, 36 or 44 · b: an original price of 100 to 999
/// reduced by a % (whole numbers only) · answer the original, b / (1 − a/100) ·
/// unit $.
/// Example: A product is discounted by 12% and now costs $198. … → 225 $.
const reverseDiscountTemplate = QuestionTemplate(
  id: 'percentages.reverse_discount',
  level: DifficultyLevel.l5,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [12, 15, 18, 22, 28, 35, 36, 44]);
    final original = pickOf(random, from: 100, to: 999);
    if (original * (100 - a) % 100 != 0) continue;
    final b = original * (100 - a) ~/ 100;
    return QuestionDraft(
      text:
          'A product is discounted by $a% and now costs '
          '\$${groupThousands(b)}. What was the original price?',
      answer: original.toDouble(),
      unit: r'$',
    );
  }
}
