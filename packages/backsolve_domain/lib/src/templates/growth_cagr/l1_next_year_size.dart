import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L1, row 2: "A market worth ${a}M grows {b}% this year. How
/// big is it next year?"
///
/// a: 20 to 900, steps of 20 · b: 10, 20, 25 or 50 · answer
/// a × (1 + b/100), in hundredths (always whole on this grid) · unit $M.
/// Example: A market worth $80M grows 25% this year. … → 100 $M.
const nextYearSizeTemplate = QuestionTemplate(
  id: 'growth_cagr.next_year_size',
  level: DifficultyLevel.l1,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  final a = pickOf(random, from: 20, to: 900, step: 20);
  final b = pick(random, const [10, 20, 25, 50]);
  // a × (100 + b) is the answer in hundredths.
  final hundredths = a * (100 + b);
  return QuestionDraft(
    text:
        'A market worth \$${groupThousands(a)}M grows $b% this year. '
        'How big is it next year?',
    answer: hundredths / 100,
    unit: r'$M',
  );
}
