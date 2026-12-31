import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Percentages L2, row 2: "Marketing costs are ${a}K, which is {b}% of
/// revenue. What is the revenue?"
///
/// b: 5, 10, 20, 25, 40 or 50 · a: b % of a revenue of 40 to 800, steps of 20
/// (always whole on this grid) · answer the revenue, a / (b/100) · unit $K.
/// Example: Marketing costs are $30K, which is 25% of revenue. … → 120 $K.
const wholeFromPartTemplate = QuestionTemplate(
  id: 'percentages.whole_from_part',
  level: DifficultyLevel.l2,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  final revenue = pickOf(random, from: 40, to: 800, step: 20);
  final b = pick(random, const [5, 10, 20, 25, 40, 50]);
  final a = revenue * b ~/ 100;
  return QuestionDraft(
    text:
        'Marketing costs are \$${groupThousands(a)}K, '
        'which is $b% of revenue. What is the revenue?',
    answer: revenue.toDouble(),
    unit: r'$K',
  );
}
