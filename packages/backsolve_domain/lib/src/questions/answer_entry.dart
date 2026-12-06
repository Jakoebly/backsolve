/// The twelve keys of the answer keypad, in keypad order (FR-012):
/// 1 2 3 / 4 5 6 / 7 8 9 / . 0 ⌫. Labels and semantics are presentation
/// concerns.
enum KeypadKey {
  digit1,
  digit2,
  digit3,
  digit4,
  digit5,
  digit6,
  digit7,
  digit8,
  digit9,
  decimalPoint,
  digit0,
  backspace;

  /// The digit this key types, or `null` for [decimalPoint] and [backspace].
  int? get digit => switch (this) {
    digit0 => 0,
    digit1 => 1,
    digit2 => 2,
    digit3 => 3,
    digit4 => 4,
    digit5 => 5,
    digit6 => 6,
    digit7 => 7,
    digit8 => 8,
    digit9 => 9,
    decimalPoint || backspace => null,
  };
}

/// The answer as typed on the keypad: an immutable value that only the
/// typing rules of FR-014 (data-model.md §2) can produce.
///
/// The text never holds more than one decimal point, more than [maxDigits]
/// digits, a leading zero followed by another digit, or a minus sign
/// (SC-007). It holds no thousands separators either: those are added for
/// display only (`formatAnswerText`).
final class AnswerEntry {
  /// Nothing typed: the answer row shows the placeholder.
  const AnswerEntry.empty() : text = '';

  const AnswerEntry._(this.text);

  /// The most digits an answer may have; the decimal point does not count.
  static const int maxDigits = 6;

  /// The raw typed text, e.g. `''`, `'0.'`, `'1234'`, `'33.3'`.
  final String text;

  /// Whether nothing is typed, so the placeholder is shown.
  bool get isEmpty => text.isEmpty;

  /// Whether at least one digit is typed (`'0'` and `'0.'` count), so the
  /// answer can be submitted.
  bool get canSubmit => digitCount > 0;

  /// The number of digits typed; the decimal point does not count.
  int get digitCount => _hasPoint ? text.length - 1 : text.length;

  bool get _hasPoint => text.contains('.');

  /// The entry after [key] is pressed. Returns this same instance when the
  /// key changes nothing: a second point, a seventh digit, a second leading
  /// zero, or backspace on an empty entry.
  AnswerEntry press(KeypadKey key) {
    switch (key) {
      case KeypadKey.backspace:
        if (isEmpty) return this;
        return AnswerEntry._(text.substring(0, text.length - 1));
      case KeypadKey.decimalPoint:
        if (_hasPoint) return this;
        return AnswerEntry._(isEmpty ? '0.' : '$text.');
      default:
        final digit = key.digit!;
        if (text == '0') {
          // A lone zero is replaced, never extended into a leading-zero run.
          return digit == 0 ? this : AnswerEntry._('$digit');
        }
        if (digitCount >= maxDigits) return this;
        return AnswerEntry._('$text$digit');
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is AnswerEntry && other.text == text;

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'AnswerEntry("$text")';
}
