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
    text: r'What is 40 as a percentage of 100?',
    answer: '40',
    unit: '%',
  ),
  // L2
  'percentages.percent_of_fives': (
    text: r'What is 30% of 760?',
    answer: '228',
    unit: null,
  ),
  'percentages.whole_from_part': (
    text:
        r'Marketing costs are $85K, which is 25% of revenue. What is the revenue?',
    answer: '340',
    unit: r'$K',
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
    text: r'A price rises 10% to $220. What was its value before?',
    answer: '200',
    unit: r'$',
  ),
  'percentages.points_vs_percent': (
    text: r'Market share rose from 4% to 17%. What is the relative increase?',
    answer: '325',
    unit: '%',
  ),
  // L5
  'percentages.reverse_discount': (
    text:
        r'A product is discounted by 35% and now costs $390. What was the original price?',
    answer: '600',
    unit: r'$',
  ),
  'percentages.net_change': (
    text:
        r'A price rises 60% and then falls 20%. What is the total percentage increase?',
    answer: '28',
    unit: '%',
  ),

  // ── Growth & CAGR ──
  // L1
  'growth_cagr.growth_rate_round': (
    text: r'Revenue grew from $60M to $75M. What is the growth rate?',
    answer: '25',
    unit: '%',
  ),
  'growth_cagr.next_year_size': (
    text: r'A market is worth $500M and grows by 50%. What is its new size?',
    answer: '750',
    unit: r'$M',
  ),
  // L2
  'growth_cagr.rule_of_72': (
    text:
        r'Sales are $70M and grow 5% per year. Using the rule of 72, how many years until they reach $140M?',
    answer: '14.4',
    unit: 'years',
  ),
  'growth_cagr.two_year_value': (
    text:
        r'Sales are $70M and grow 50% per year. What are the sales after 2 years?',
    answer: '157.5',
    unit: r'$M',
  ),
  // L3
  'growth_cagr.growth_needed': (
    text:
        r'Revenue is $24M and the target is $28M. What growth rate is needed to meet the target?',
    answer: '16.7',
    unit: '%',
  ),
  'growth_cagr.two_year_total': (
    text: r'Sales grow 22% per year for 2 years. What is the total growth?',
    answer: '48.8',
    unit: '%',
  ),
  // L4
  'growth_cagr.growth_rate_decimal': (
    text: r'Revenue grew from $3.4M to $4.4M. What is the growth rate?',
    answer: '29.4',
    unit: '%',
  ),
  'growth_cagr.cagr_exact': (
    text: r'Revenue grew from $100M to $256M in 2 years. What is the CAGR?',
    answer: '60',
    unit: '%',
  ),
  // L5
  'growth_cagr.cagr_three_years': (
    text: r'Revenue grew from $1,000M to $1,816M in 3 years. What is the CAGR?',
    answer: '22',
    unit: '%',
  ),
  'growth_cagr.implied_start': (
    text: r'Revenue grew by 50% per year to $427.5M. What was it 2 years ago?',
    answer: '190',
    unit: r'$M',
  ),

  // ── Margins & Breakeven ──
  // L1
  'margins_breakeven.profit_from_margin': (
    text: r'Revenue is $760M and the profit margin is 50%. What is the profit?',
    answer: '380',
    unit: r'$M',
  ),
  'margins_breakeven.margin_easy': (
    text: r'Revenue is $100M and profit is $25M. What is the profit margin?',
    answer: '25',
    unit: '%',
  ),
  // L2
  'margins_breakeven.gross_margin': (
    text:
        r'A product sells for $20 and costs $14 to make. What is the gross margin?',
    answer: '30',
    unit: '%',
  ),
  'margins_breakeven.breakeven_units_easy': (
    text:
        r'Fixed costs are $50K and each unit contributes $20. How many units are needed to break even?',
    answer: '2,500',
    unit: 'units',
  ),
  // L3
  'margins_breakeven.margin_from_costs': (
    text: r'Revenue is $24M and costs are $15M. What is the profit margin?',
    answer: '37.5',
    unit: '%',
  ),
  'margins_breakeven.breakeven_units': (
    text:
        r'Price is $47 and variable cost is $35 per unit. Fixed costs are $432K. How many units are needed to break even?',
    answer: '36,000',
    unit: 'units',
  ),
  // L4
  'margins_breakeven.price_for_margin': (
    text:
        r'A product costs $8 to make. What price gives a gross margin of 80%?',
    answer: '40',
    unit: r'$',
  ),
  'margins_breakeven.breakeven_revenue': (
    text:
        r'Fixed costs are $25M and the contribution margin is 40%. What is the breakeven revenue?',
    answer: '62.5',
    unit: r'$M',
  ),
  // L5
  'margins_breakeven.margin_after_price_rise': (
    text:
        r'The profit margin is 25%. The price rises 15% and costs stay the same. What is the new margin?',
    answer: '34.8',
    unit: '%',
  ),
  'margins_breakeven.units_for_margin': (
    text:
        r'Price is $80 and variable cost is $35 per unit. Fixed costs are $130K. How many units are needed for a profit margin of 25%?',
    answer: '5,200',
    unit: 'units',
  ),
};

/// Every registered template with the category it is registered on.
List<(CategoryDefinition, QuestionTemplate)> _registered() => [
  for (final category in categoryRegistry)
    for (final template in category.templates) (category, template),
];

void main() {
  test('pins all 30 templates of docs/question_templates.md', () {
    expect(snapshots, hasLength(30));
  });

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
