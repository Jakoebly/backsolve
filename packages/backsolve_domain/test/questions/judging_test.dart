import 'dart:math';

import 'package:backsolve_domain/src/categories/category_registry.dart';
import 'package:backsolve_domain/src/models/answer_mode.dart';
import 'package:backsolve_domain/src/models/difficulty_level.dart';
import 'package:backsolve_domain/src/questions/judging.dart';
import 'package:backsolve_domain/src/questions/question.dart';
import 'package:test/test.dart';

Question _question(double answer, int decimals) => Question(
  categoryId: 'fake',
  templateId: 'fake.t',
  level: DifficultyLevel.l4,
  text: 'q',
  answer: answer,
  decimals: decimals,
);

/// 33.333…: the spec's reference question ($4.2M → $5.6M), shown as 33.3.
final _third = _question(100 / 3, 1);
final _zero = _question(0, 0);
final _ninety = _question(90, 0);
final _thousands = _question(3000, 0);
final _rounded = _question(12.46, 1); // shown as 12.5
final _halfUp = _question(0.15, 1); // a tie, rounded half-up to 0.2
final _tenFive = _question(10.5, 1);
final _cagr = _question(11.9996, 1); // shown as 12.0
final _sixDigits = _question(100000, 0);

const _exact = AnswerMode.exact;
const _estimation = AnswerMode.estimation;

/// The SC-002 reference table: question, typed text, mode, verdict.
final _table = <(Question, String, AnswerMode, bool)>[
  // The spec's 33.333… cases (Exact compares at one decimal).
  (_third, '33.3', _exact, true),
  (_third, '33.30', _exact, true),
  (_third, '33.300', _exact, true),
  (_third, '33.4', _exact, false),
  (_third, '33', _exact, false),
  (_third, '33.', _exact, false),
  (_third, '33.33', _exact, false),
  // … and in Estimation (±2 % of the unrounded 33.333…: 32.666…–34.000…).
  (_third, '32.67', _estimation, true),
  (_third, '34.00', _estimation, true),
  (_third, '34', _estimation, true),
  (_third, '33.3', _estimation, true),
  (_third, '33', _estimation, true),
  (_third, '32.6', _estimation, false),
  (_third, '32.66', _estimation, false),
  (_third, '34.1', _estimation, false),
  (_third, '34.01', _estimation, false),
  // Expected 0, both modes.
  (_zero, '0', _exact, true),
  (_zero, '0.', _exact, true),
  (_zero, '0.0', _exact, true),
  (_zero, '0.000', _exact, true),
  (_zero, '0.1', _exact, false),
  (_zero, '1', _exact, false),
  (_zero, '0', _estimation, true),
  (_zero, '0.', _estimation, true),
  (_zero, '0.000001', _estimation, false),
  // Whole answers and a trailing point.
  (_ninety, '90', _exact, true),
  (_ninety, '90.', _exact, true),
  (_ninety, '90.0', _exact, true),
  (_ninety, '90.5', _exact, false),
  (_ninety, '9', _exact, false),
  (_ninety, '900', _exact, false),
  (_ninety, '88.2', _estimation, true),
  (_ninety, '91.8', _estimation, true),
  (_ninety, '88.1', _estimation, false),
  (_ninety, '91.9', _estimation, false),
  // Thousands: typed without commas against an answer shown as 3,000.
  (_thousands, '3000', _exact, true),
  (_thousands, '3000.00', _exact, true),
  (_thousands, '300', _exact, false),
  (_thousands, '30000', _exact, false),
  (_thousands, '2940', _estimation, true),
  (_thousands, '3060', _estimation, true),
  (_thousands, '2939', _estimation, false),
  (_thousands, '3061', _estimation, false),
  (_sixDigits, '100000', _exact, true),
  (_sixDigits, '99999', _exact, false),
  // Rounding at the displayed precision, half-up.
  (_rounded, '12.5', _exact, true),
  (_rounded, '12.50', _exact, true),
  (_rounded, '12.4', _exact, false),
  (_rounded, '12.46', _exact, false),
  (_halfUp, '0.2', _exact, true),
  (_halfUp, '0.1', _exact, false),
  (_tenFive, '10.5', _exact, true),
  (_tenFive, '10.50', _exact, true),
  (_tenFive, '10', _exact, false),
  (_tenFive, '11', _exact, false),
  (_cagr, '12.0', _exact, true),
  (_cagr, '12', _exact, true),
  (_cagr, '11.9', _exact, false),
  // Estimation measures from the unrounded value, not the shown 12.5.
  (_rounded, '12.22', _estimation, true),
  (_rounded, '12.21', _estimation, false),
  (_rounded, '12.7', _estimation, true),
  (_rounded, '12.71', _estimation, false),
];

void main() {
  test('estimationTolerance is ±2 %', () {
    expect(estimationTolerance, 0.02);
  });

  test('the reference table has at least 40 rows (SC-002)', () {
    expect(_table.length, greaterThanOrEqualTo(40));
  });

  group('SC-002 reference table', () {
    for (final (question, typed, mode, expected) in _table) {
      test(
        '${mode.name}: "$typed" for ${question.answer} '
        '(shown ${question.displayAnswer}) → '
        '${expected ? 'correct' : 'wrong'}',
        () => expect(judge(question, typed, mode), expected),
      );
    }
  });

  group('text that is not a keypad number is never correct', () {
    for (final typed in ['', '.', '1.2.3', '-5', '3,000', ' 3', 'abc']) {
      test('"$typed"', () {
        expect(judge(_thousands, typed, _exact), isFalse);
        expect(judge(_thousands, typed, _estimation), isFalse);
      });
    }
  });

  test('the shown answer is always judged correct in Exact mode', () {
    // Typing exactly what the incorrect feedback shows as the expected
    // answer (minus its commas) must pass, for every template.
    for (final category in categoryRegistry) {
      for (final template in category.templates) {
        final random = Random(42);
        for (var i = 0; i < 200; i++) {
          final draft = template.generate(random);
          final question = Question(
            categoryId: category.id,
            templateId: template.id,
            level: template.level,
            text: draft.text,
            answer: draft.answer,
            decimals: draft.decimals,
            unit: draft.unit,
          );
          final typed = question.displayAnswer.replaceAll(',', '');
          expect(
            judge(question, typed, _exact),
            isTrue,
            reason: '${template.id}: "${draft.text}" → $typed',
          );
        }
      }
    }
  });

  test('Judgement has value equality', () {
    final a = Judgement(
      question: _third,
      typed: '33.3',
      correct: true,
      elapsed: const Duration(seconds: 4),
    );
    final b = Judgement(
      question: _question(100 / 3, 1),
      typed: '33.3',
      correct: true,
      elapsed: const Duration(seconds: 4),
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(
      a,
      isNot(
        Judgement(
          question: _third,
          typed: '33.3',
          correct: true,
          elapsed: const Duration(seconds: 5),
        ),
      ),
    );
  });
}
