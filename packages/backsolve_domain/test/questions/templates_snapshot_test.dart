import 'dart:math';

import 'package:backsolve_domain/src/categories/category_registry.dart';
import 'package:backsolve_domain/src/models/category_definition.dart';
import 'package:backsolve_domain/src/questions/question.dart';
import 'package:backsolve_domain/src/questions/question_template.dart';
import 'package:test/test.dart';

/// The first draw of every template with `Random(1)`, pinned: text, display
/// answer and unit. Any change to a template's wording, ranges or formula
/// shows up here. Wording changes go into `docs/question_templates.md` first.
///
/// One slot per template, in the order of `docs/question_templates.md`. Each
/// template task replaces its slot comment with its entry.
const snapshots = <String, ({String text, String answer, String? unit})>{
  // ── Percentages ──
  // L1
  'percentages.percent_of_easy': (
    text: r'What is 10% of 180?',
    answer: '18',
    unit: null,
  ),
  'percentages.what_percent_easy': (
    text: r'What percent of 100 is 40?',
    answer: '40',
    unit: '%',
  ),
  // L2
  'percentages.percent_of_fives': (
    text: r'What is 30% of 760?',
    answer: '228',
    unit: null,
  ),
  'percentages.percent_increase_round': (
    text: r'Sales rose from $50K to $65K. What is the percentage increase?',
    answer: '30',
    unit: '%',
  ),
  // L3
  'percentages.percent_of_any': (
    text: r'What is 72% of 890?',
    answer: '640.8',
    unit: null,
  ),
  'percentages.percent_decrease': (
    text: r'Costs fell from $24M to $15M. What is the percentage decrease?',
    answer: '37.5',
    unit: '%',
  ),
  // L4
  'percentages.reverse_increase': (
    text: r'After a 10% increase, the price is $220. What was it before?',
    answer: '200',
    unit: null,
  ),
  'percentages.points_vs_percent': (
    text: r'Market share rose from 4% to 17%. By what percentage did it grow?',
    answer: '325',
    unit: '%',
  ),
  // L5
  'percentages.reverse_discount': (
    text:
        r'After a 35% discount, a product sells for $390. What was the original price?',
    answer: '600',
    unit: null,
  ),
  'percentages.net_change': (
    text:
        r'A price rises 60% and then falls 20%. What is the net percentage increase?',
    answer: '28',
    unit: '%',
  ),

  // ── Growth & CAGR ──
  // L1
  // growth_cagr.growth_rate_round (T021)
  // growth_cagr.next_year_size (T022)
  // L2
  // growth_cagr.rule_of_72 (T023)
  // growth_cagr.two_year_value (T024)
  // L3
  // growth_cagr.growth_needed (T025)
  // growth_cagr.two_year_total (T026)
  // L4
  // growth_cagr.growth_rate_decimal (T027)
  // growth_cagr.cagr_exact (T028)
  // L5
  // growth_cagr.cagr_three_years (T029)
  // growth_cagr.implied_start (T030)

  // ── Margins & Breakeven ──
  // L1
  // margins_breakeven.profit_from_margin (T031)
  // margins_breakeven.margin_easy (T032)
  // L2
  // margins_breakeven.gross_margin (T033)
  // margins_breakeven.breakeven_units_easy (T034)
  // L3
  // margins_breakeven.margin_from_costs (T035)
  // margins_breakeven.breakeven_units (T036)
  // L4
  // margins_breakeven.price_for_margin (T037)
  // margins_breakeven.breakeven_revenue (T038)
  // L5
  // margins_breakeven.margin_after_price_rise (T039)
  // margins_breakeven.units_for_profit (T040)
};

/// Every registered template with the category it is registered on.
List<(CategoryDefinition, QuestionTemplate)> _registered() => [
  for (final category in categoryRegistry)
    for (final template in category.templates) (category, template),
];

void main() {
  test('every registered template is pinned and every pin is registered', () {
    final registeredIds = {for (final (_, t) in _registered()) t.id};
    expect(
      registeredIds.difference(snapshots.keys.toSet()),
      isEmpty,
      reason: 'registered templates without a snapshot',
    );
    expect(
      snapshots.keys.toSet().difference(registeredIds),
      isEmpty,
      reason: 'snapshots of templates that are not registered',
    );
  });

  group('first draw with Random(1)', () {
    for (final MapEntry(key: id, value: expected) in snapshots.entries) {
      test(id, () {
        final match = _registered().where((entry) => entry.$2.id == id);
        expect(match, hasLength(1), reason: '$id is registered exactly once');
        final (category, template) = match.single;

        final draft = template.generate(Random(1));
        final question = Question(
          categoryId: category.id,
          templateId: template.id,
          level: template.level,
          text: draft.text,
          answer: draft.answer,
          decimals: draft.decimals,
          unit: draft.unit,
        );

        expect(question.text, expected.text);
        expect(question.displayAnswer, expected.answer);
        expect(question.unit, expected.unit);
      });
    }
  });
}
