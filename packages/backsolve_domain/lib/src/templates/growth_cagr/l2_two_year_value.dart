import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L2, row 2: "Sales are ${a}M and grow {b}% per year. What are
/// the sales after 2 years?"
///
/// a: 10 to 90, steps of 10 · b: 10, 20, 30 or 50 · answer a × (1 + b/100)²,
/// computed in integers as a × (100 + b)² / 10,000. On this grid that is a
/// whole number of tenths (never a tie) · unit $M.
/// Example: Sales are $50M and grow 10% per year. … → 60.5 $M.
const twoYearValueTemplate = QuestionTemplate(
  id: 'growth_cagr.two_year_value',
  level: DifficultyLevel.l2,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  final a = pickOf(random, from: 10, to: 90, step: 10);
  final b = pick(random, const [10, 20, 30, 50]);
  // a × (100 + b)² is the answer in ten-thousandths; a and 100 + b are
  // multiples of 10, so it divides by 1,000 into whole tenths.
  final tenths = a * (100 + b) * (100 + b) ~/ 1000;
  return QuestionDraft(
    text:
        'Sales are \$${groupThousands(a)}M and grow $b% per year. '
        'What are the sales after 2 years?',
    answer: tenths / 10,
    unit: r'$M',
  );
}
