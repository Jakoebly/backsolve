import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L2, row 1: "Sales are ${a}M and grow {b}% per year. Using
/// the rule of 72, how many years until they reach ${c}M?"
///
/// a: 10 to 90, steps of 10 · b: 2, 3, 4, 5, 6, 8, 9, 10, 12, 15, 16, 18, 20
/// or 24 · c: double a, or quadruple a from 6 % up · answer 72 / b per
/// doubling, in tenths (never a tie) · unit years.
/// Example: Sales are $50M and grow 8% per year. Using the rule of 72, how
/// many years until they reach $100M? → 9 years.
const ruleOf72Template = QuestionTemplate(
  id: 'growth_cagr.rule_of_72',
  level: DifficultyLevel.l2,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  final a = pickOf(random, from: 10, to: 90, step: 10);
  final b = pick(random, const [
    2, 3, 4, 5, 6, 8, 9, 10, 12, 15, 16, 18, 20, 24, //
  ]);
  // Below 6 % quadrupling takes 28 years or more, so only doubling is asked.
  final doublings = b < 6 ? 1 : pick(random, const [1, 2]);
  final c = a * (doublings == 1 ? 2 : 4);
  // Every listed rate divides 720, so 72 / b is a whole number of tenths.
  final tenths = 720 ~/ b * doublings;
  return QuestionDraft(
    text:
        'Sales are \$${a}M and grow $b% per year. '
        'Using the rule of 72, how many years until they reach \$${c}M?',
    answer: tenths / 10,
    unit: 'years',
  );
}
