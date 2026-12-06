import 'dart:math';

import '../../models/difficulty_level.dart';
import '../../questions/question_template.dart';
import '../../questions/template_helpers.dart';

/// Growth & CAGR L2, row 1: "Using the rule of 72, how many years does it
/// take to double at {a}% a year?"
///
/// a: 2, 3, 4, 5, 6, 8, 9, 10, 12, 15, 16, 18, 20, 24, 30 or 36 · answer
/// 72 / a, in tenths (never a tie) · unit years.
/// Example: … double at 8% a year? → 9 years.
///
/// Only 16 distinct texts: the L2 pool relies on `two_year_value` for its
/// FR-026 size.
const ruleOf72Template = QuestionTemplate(
  id: 'growth_cagr.rule_of_72',
  level: DifficultyLevel.l2,
  generate: _generate,
);

QuestionDraft _generate(Random random) {
  final a = pick(random, const [
    2, 3, 4, 5, 6, 8, 9, 10, 12, 15, 16, 18, 20, 24, 30, 36, //
  ]);
  // Every listed rate divides 720, so 72 / a is a whole number of tenths.
  final tenths = 720 ~/ a;
  return QuestionDraft(
    text:
        'Using the rule of 72, how many years does it take to double at '
        '$a% a year?',
    answer: tenths / 10,
    unit: 'years',
  );
}
