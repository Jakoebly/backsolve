import '../models/answer_mode.dart';
import 'question.dart';

/// The Estimation tolerance: an answer within ±2 % of the unrounded expected
/// value is correct, boundaries included (FR-016, research R-05).
const double estimationTolerance = 0.02;

/// One submitted answer and its verdict.
final class Judgement {
  const Judgement({
    required this.question,
    required this.typed,
    required this.correct,
    required this.elapsed,
  });

  /// The question the answer was given to.
  final Question question;

  /// The raw text as typed (no thousands separators); shown struck through
  /// when wrong.
  final String typed;

  /// The verdict of [judge].
  final bool correct;

  /// The answering time of the question (research R-07), the input of the
  /// adaptive level rule.
  final Duration elapsed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Judgement &&
          other.question == question &&
          other.typed == typed &&
          other.correct == correct &&
          other.elapsed == elapsed;

  @override
  int get hashCode => Object.hash(question, typed, correct, elapsed);

  @override
  String toString() =>
      'Judgement("$typed" for ${question.displayAnswer}: '
      '${correct ? 'correct' : 'wrong'}, $elapsed)';
}

/// Whether [typed] answers [question] correctly in [mode] (FR-016).
///
/// [typed] is the raw keypad text: digits and at most one point, no
/// thousands separators. A trailing point is harmless (`'33.'` is 33).
///
/// - **Exact** compares scaled integers, not doubles: the typed value must
///   equal the expected answer rounded half-up at the question's displayed
///   precision. Trailing zeros are harmless (`'33.30'` = 33.3); extra
///   non-zero digits are wrong (`'33.33'` ≠ 33.3).
/// - **Estimation** accepts `|typed − answer| ≤ 0.02 × answer`, with a
///   relative epsilon of 1e-9 so the inclusive boundaries survive
///   floating-point error. An expected 0 accepts only 0.
///
/// Text that is not a keypad number (empty, no digit, a second point, any
/// other character) is never correct.
bool judge(Question question, String typed, AnswerMode mode) {
  final value = _parse(typed);
  if (value == null) return false;
  switch (mode) {
    case AnswerMode.exact:
      final expected = _roundHalfUp(question.answer, question.decimals);
      final scale = value.scale > question.decimals
          ? value.scale
          : question.decimals;
      return value.digits * _pow10(scale - value.scale) ==
          expected * _pow10(scale - question.decimals);
    case AnswerMode.estimation:
      final answer = question.answer;
      final typedValue = value.digits / _pow10(value.scale);
      final epsilon = 1e-9 * (answer > 1 ? answer : 1);
      return (typedValue - answer).abs() <=
          estimationTolerance * answer + epsilon;
  }
}

/// A typed decimal as `digits / 10^scale`: `'33.30'` → (3330, 2),
/// `'33.'` → (33, 0), `'0.5'` → (5, 1).
typedef _Scaled = ({int digits, int scale});

final RegExp _keypadNumber = RegExp(r'^(\d*)(?:\.(\d*))?$');

_Scaled? _parse(String typed) {
  final match = _keypadNumber.firstMatch(typed);
  if (match == null) return null;
  final whole = match.group(1)!;
  final fraction = match.group(2) ?? '';
  if (whole.isEmpty && fraction.isEmpty) return null;
  return (digits: int.parse('$whole$fraction'), scale: fraction.length);
}

/// [answer] × 10^[decimals], rounded half-up, exactly as
/// `Question.displayAnswer` rounds it, so the value judged correct is the
/// one shown as the expected answer.
int _roundHalfUp(double answer, int decimals) =>
    (answer * _pow10(decimals) + 0.5 + 1e-9).floor();

int _pow10(int exponent) {
  var result = 1;
  for (var i = 0; i < exponent; i++) {
    result *= 10;
  }
  return result;
}
