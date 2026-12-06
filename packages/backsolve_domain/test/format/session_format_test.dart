import 'package:backsolve_domain/src/categories/category_registry.dart';
import 'package:backsolve_domain/src/format/session_format.dart';
import 'package:backsolve_domain/src/models/difficulty_level.dart';
import 'package:backsolve_domain/src/models/session_type.dart';
import 'package:test/test.dart';

void main() {
  group('sessionTitleName (FR-008)', () {
    test('one category → its registered name', () {
      expect(sessionTitleName(['percentages']), 'Percentages');
      expect(sessionTitleName(['growth_cagr']), 'Growth & CAGR');
      expect(sessionTitleName(['big_numbers']), 'Big Numbers');
    });

    test('several categories → "Mixed Categories"', () {
      expect(
        sessionTitleName(['percentages', 'growth_cagr']),
        'Mixed Categories',
      );
      expect(
        sessionTitleName([for (final c in categoryRegistry) c.id]),
        'Mixed Categories',
      );
    });

    test('an empty list or an unregistered single id throws', () {
      expect(() => sessionTitleName(const []), throwsArgumentError);
      expect(() => sessionTitleName(['nope']), throwsArgumentError);
    });
  });

  test('sessionTypeLabel', () {
    expect(sessionTypeLabel(SessionType.fixedSet), '(Fixed)');
    expect(sessionTypeLabel(SessionType.timed), '(Timed)');
    expect(sessionTypeLabel(SessionType.open), '(Open)');
  });

  group('formatClock (rounded up, never negative)', () {
    test('the start reads 1:00', () {
      expect(formatClock(const Duration(seconds: 60)), '1:00');
    });

    test('40.2 s reads 0:41', () {
      expect(formatClock(const Duration(milliseconds: 40200)), '0:41');
    });

    test('a hair above a second rounds up', () {
      expect(formatClock(const Duration(seconds: 59, microseconds: 1)), '1:00');
      expect(formatClock(const Duration(microseconds: 1)), '0:01');
      expect(formatClock(const Duration(seconds: 8)), '0:08');
    });

    test('zero and below read 0:00', () {
      expect(formatClock(Duration.zero), '0:00');
      expect(formatClock(const Duration(seconds: -3)), '0:00');
    });

    test('minutes past one', () {
      expect(formatClock(const Duration(seconds: 125)), '2:05');
    });
  });

  group('isFinalSeconds (reads 0:10 or less)', () {
    test('10.0 s is final, 10.01 s is not', () {
      expect(isFinalSeconds(const Duration(seconds: 10)), isTrue);
      expect(isFinalSeconds(const Duration(milliseconds: 10010)), isFalse);
    });

    test('the start is not final, zero is', () {
      expect(isFinalSeconds(const Duration(seconds: 60)), isFalse);
      expect(isFinalSeconds(const Duration(seconds: 8)), isTrue);
      expect(isFinalSeconds(Duration.zero), isTrue);
    });
  });

  test('formatLevelLabel', () {
    expect(formatLevelLabel(DifficultyLevel.l1), 'LEVEL 1');
    expect(formatLevelLabel(DifficultyLevel.l4), 'LEVEL 4');
  });

  group('formatAnswerText', () {
    final cases = {
      '': '',
      '0': '0',
      '0.': '0.',
      '0.5': '0.5',
      '33.3': '33.3',
      '999': '999',
      '1000': '1,000',
      '1234.': '1,234.',
      '1234.5': '1,234.5',
      '12345.6': '12,345.6',
      '123456': '123,456',
      '100000': '100,000',
      '0.12345': '0.12345',
      // Idempotent: an already grouped display answer is unchanged.
      '3,000': '3,000',
      '100,000': '100,000',
      '12,345.6': '12,345.6',
    };
    for (final MapEntry(key: raw, value: shown) in cases.entries) {
      test('"$raw" → "$shown"', () => expect(formatAnswerText(raw), shown));
    }
  });
}
