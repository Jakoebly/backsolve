import 'dart:math';

import 'package:backsolve_domain/src/questions/answer_entry.dart';
import 'package:test/test.dart';

/// The key typed by [c]: a digit, `.`, or `<` for backspace.
KeypadKey _key(String c) => switch (c) {
  '.' => KeypadKey.decimalPoint,
  '<' => KeypadKey.backspace,
  _ => KeypadKey.values.firstWhere((k) => k.digit == int.parse(c)),
};

/// The entry after typing [keys] (see [_key]) on an empty one.
AnswerEntry _type(String keys) {
  var entry = const AnswerEntry.empty();
  for (final c in keys.split('')) {
    entry = entry.press(_key(c));
  }
  return entry;
}

/// The SC-007 invariants every reachable entry holds.
void _expectValid(AnswerEntry entry, String reason) {
  final text = entry.text;
  expect(text, matches(RegExp(r'^[0-9.]*$')), reason: reason);
  expect('.'.allMatches(text).length, lessThanOrEqualTo(1), reason: reason);
  expect(
    text.replaceAll('.', '').length,
    lessThanOrEqualTo(AnswerEntry.maxDigits),
    reason: reason,
  );
  expect(text, isNot(matches(RegExp(r'^0\d'))), reason: reason);
  expect(text, isNot(contains('-')), reason: reason);
  expect(entry.digitCount, text.replaceAll('.', '').length, reason: reason);
  expect(entry.canSubmit, entry.digitCount > 0, reason: reason);
  expect(entry.isEmpty, text.isEmpty, reason: reason);
}

void main() {
  group('KeypadKey', () {
    test('has the twelve keys in keypad order', () {
      expect(KeypadKey.values, [
        KeypadKey.digit1,
        KeypadKey.digit2,
        KeypadKey.digit3,
        KeypadKey.digit4,
        KeypadKey.digit5,
        KeypadKey.digit6,
        KeypadKey.digit7,
        KeypadKey.digit8,
        KeypadKey.digit9,
        KeypadKey.decimalPoint,
        KeypadKey.digit0,
        KeypadKey.backspace,
      ]);
    });

    test('digit is the typed digit, null for . and ⌫', () {
      expect(
        [for (final k in KeypadKey.values) k.digit],
        [1, 2, 3, 4, 5, 6, 7, 8, 9, null, 0, null],
      );
    });
  });

  group('typing rules (data-model.md §2)', () {
    test('empty: nothing to submit', () {
      const entry = AnswerEntry.empty();
      expect(entry.text, '');
      expect(entry.isEmpty, isTrue);
      expect(entry.canSubmit, isFalse);
      expect(entry.digitCount, 0);
    });

    test('a digit on empty types that digit', () {
      for (var d = 1; d <= 9; d++) {
        expect(_type('$d').text, '$d');
      }
      expect(_type('0').text, '0');
    });

    test('. on empty → 0.', () {
      final entry = _type('.');
      expect(entry.text, '0.');
      expect(entry.canSubmit, isTrue, reason: '"0." counts as a digit typed');
      expect(entry.digitCount, 1);
    });

    test('0 then 0 → 0, the same instance', () {
      final zero = _type('0');
      expect(zero.text, '0');
      expect(zero.canSubmit, isTrue);
      expect(zero.press(KeypadKey.digit0), same(zero));
    });

    test('0 then 5 → 5 (the zero is replaced)', () {
      expect(_type('05').text, '5');
      expect(_type('0.5').text, '0.5', reason: 'a point keeps the zero');
    });

    test('a second . is ignored', () {
      final entry = _type('3.1');
      expect(entry.press(KeypadKey.decimalPoint), same(entry));
      expect(_type('3.1.4').text, '3.14');
      expect(_type('..').text, '0.');
    });

    test('the 7th digit is ignored, the point does not count', () {
      final six = _type('123456');
      expect(six.digitCount, 6);
      expect(six.press(KeypadKey.digit7), same(six));
      expect(_type('1234567').text, '123456');
      expect(_type('1234.567').text, '1234.56');
      expect(_type('0.123456').text, '0.12345');
      expect(_type('12345.6').text, '12345.6');
    });

    test('a point can still follow six digits', () {
      expect(_type('123456.').text, '123456.');
      expect(_type('123456.7').text, '123456.');
    });

    test('⌫ on empty does nothing', () {
      const entry = AnswerEntry.empty();
      expect(entry.press(KeypadKey.backspace), same(entry));
    });

    test('⌫ removes the last character', () {
      expect(_type('12.5<').text, '12.');
      expect(_type('12.5<<').text, '12');
      expect(_type('.<').text, '0', reason: '"0." minus the point');
    });

    test('deleting the last character → empty, canSubmit false', () {
      final entry = _type('7<');
      expect(entry.isEmpty, isTrue);
      expect(entry.canSubmit, isFalse);
      expect(entry, const AnswerEntry.empty());
    });

    test('there is no minus key, so the value is never negative', () {
      expect(KeypadKey.values.map((k) => k.name), isNot(contains('minus')));
    });

    test('value equality on the text', () {
      expect(_type('42'), _type('42'));
      expect(_type('42').hashCode, _type('42').hashCode);
      expect(_type('42'), isNot(_type('4.2')));
    });
  });

  test('SC-007: 10 000 random key sequences never break the rules', () {
    final random = Random(7);
    for (var sequence = 0; sequence < 10000; sequence++) {
      var entry = const AnswerEntry.empty();
      final length = random.nextInt(25);
      final typed = StringBuffer();
      for (var i = 0; i < length; i++) {
        final key = KeypadKey.values[random.nextInt(KeypadKey.values.length)];
        typed.write(key.digit ?? (key == KeypadKey.backspace ? '<' : '.'));
        final next = entry.press(key);
        if (next.text == entry.text) {
          expect(next, same(entry), reason: 'a no-op key keeps the instance');
        }
        entry = next;
        _expectValid(entry, 'sequence $sequence: "$typed" → "${entry.text}"');
      }
    }
  });
}
