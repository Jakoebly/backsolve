import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Margins & Breakeven L2, row 1: "A product sells for ${a} and costs ${b}
/// to make. What is the gross margin?"
///
/// a: 20, 25, 40, 50, 60, 80, 100, 120, 150, 200, 250 or 400 · b: a less
/// 10, 20, 25, 30, 40, 50, 60 or 75 % (whole numbers only) · answer
/// (a − b) / a × 100, the drawn percentage · unit %.
/// Example: A product sells for $80 and costs $60 to make. … → 25 %.
const grossMarginTemplate = QuestionTemplate(
  id: 'margins_breakeven.gross_margin',
  level: DifficultyLevel.l2,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  while (true) {
    final a = pick(random, const [
      20, 25, 40, 50, 60, 80, 100, 120, 150, 200, 250, 400, //
    ]);
    final margin = pick(random, const [10, 20, 25, 30, 40, 50, 60, 75]);
    if (a * (100 - margin) % 100 != 0) continue;
    final b = a * (100 - margin) ~/ 100;
    return QuestionDraft(
      text:
          'A product sells for \$${groupThousands(a)} and costs '
          '\$${groupThousands(b)} to make. What is the gross margin?',
      answer: margin.toDouble(),
      unit: '%',
    );
  }
}
