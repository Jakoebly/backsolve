import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L5, row 2: "After two years of {a}% annual growth, revenue
/// is ${b}M. What was it two years ago?"
///
/// a: 10, 20, 30, 40 or 50 · b: a starting value of 20 to 990 (steps of 10)
/// grown a % a year for two years, at most one decimal, printed whole or
/// with one decimal · answer the start, b / (1 + a/100)² · unit $M.
/// Example: After two years of 20% annual growth, revenue is $144M. … →
/// 100 $M.
const impliedStartTemplate = QuestionTemplate(
  id: 'growth_cagr.implied_start',
  level: DifficultyLevel.l5,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [10, 20, 30, 40, 50]);
    final start = pickOf(random, from: 20, to: 990, step: 10);
    // start × (100 + a)² is b in ten-thousandths; keep at most one decimal.
    final grown = start * (100 + a) * (100 + a);
    if (grown % 1000 != 0) continue;
    final bTenths = grown ~/ 1000;
    final b = bTenths % 10 == 0
        ? groupThousands(bTenths ~/ 10)
        : formatMoney(bTenths / 10, decimals: 1);
    return QuestionDraft(
      text:
          'After two years of $a% annual growth, revenue is \$${b}M. '
          'What was it two years ago?',
      answer: start.toDouble(),
      unit: r'$M',
    );
  }
}
