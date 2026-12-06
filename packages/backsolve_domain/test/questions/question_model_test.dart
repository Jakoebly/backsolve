import 'dart:math';

import 'package:backsolve_domain/src/models/category_definition.dart';
import 'package:backsolve_domain/src/models/difficulty_level.dart';
import 'package:backsolve_domain/src/questions/question.dart';
import 'package:backsolve_domain/src/questions/question_template.dart';
import 'package:backsolve_domain/src/questions/template_helpers.dart';
import 'package:test/test.dart';

QuestionDraft _fakeDraft(Random random) =>
    QuestionDraft(text: 'What is ${random.nextInt(9)} + 1?', answer: 1);

const _fakeL1 = QuestionTemplate(
  id: 'fake.l1',
  level: DifficultyLevel.l1,
  generate: _fakeDraft,
);
const _fakeL3a = QuestionTemplate(
  id: 'fake.l3a',
  level: DifficultyLevel.l3,
  generate: _fakeDraft,
);
const _fakeL3b = QuestionTemplate(
  id: 'fake.l3b',
  level: DifficultyLevel.l3,
  generate: _fakeDraft,
);

Question _question(double answer, int decimals) => Question(
  categoryId: 'fake',
  templateId: 'fake.t',
  level: DifficultyLevel.l1,
  text: 'q',
  answer: answer,
  decimals: decimals,
);

void main() {
  group('pick / pickOf', () {
    test('pick returns elements of the list and reaches all of them', () {
      final random = Random(3);
      const values = ['a', 'b', 'c'];
      final seen = {for (var i = 0; i < 200; i++) pick(random, values)};
      expect(seen, values.toSet());
    });

    test('pick rejects an empty list', () {
      expect(() => pick(Random(1), const <int>[]), throwsArgumentError);
    });

    test('pickOf stays on its grid and in range over 1 000 draws', () {
      final random = Random(11);
      final seen = <int>{};
      for (var i = 0; i < 1000; i++) {
        final n = pickOf(random, from: 40, to: 960, step: 20);
        expect(n, inInclusiveRange(40, 960));
        expect((n - 40) % 20, 0, reason: '$n is off the step-20 grid');
        seen.add(n);
      }
      // 47 grid points; both ends are reachable.
      expect(seen, containsAll([40, 960]));
      expect(seen.length, 47);
    });

    test('pickOf defaults to step 1 and never passes an off-grid end', () {
      final random = Random(5);
      for (var i = 0; i < 1000; i++) {
        expect(pickOf(random, from: 2, to: 4), inInclusiveRange(2, 4));
        final n = pickOf(random, from: 10, to: 25, step: 10);
        expect(n, anyOf(10, 20));
      }
    });

    test('pickOf rejects a reversed range and a non-positive step', () {
      expect(() => pickOf(Random(1), from: 5, to: 4), throwsArgumentError);
      expect(
        () => pickOf(Random(1), from: 1, to: 4, step: 0),
        throwsArgumentError,
      );
    });
  });

  group('groupThousands / formatMoney', () {
    test('groupThousands', () {
      expect(groupThousands(0), '0');
      expect(groupThousands(999), '999');
      expect(groupThousands(1240), '1,240');
      expect(groupThousands(100000), '100,000');
      expect(groupThousands(1234567), '1,234,567');
      expect(groupThousands(-5000), '-5,000');
    });

    test('formatMoney', () {
      expect(formatMoney(1240), '1,240');
      expect(formatMoney(4.2, decimals: 1), '4.2');
      expect(formatMoney(5, decimals: 1), '5.0');
      expect(formatMoney(1124), '1,124');
      expect(formatMoney(1234.5, decimals: 1), '1,234.5');
      expect(formatMoney(0.1 * 3, decimals: 1), '0.3');
    });
  });

  group('isWhole / isRoundingTie', () {
    test('isWhole tolerates float noise only', () {
      expect(isWhole(12), isTrue);
      expect(isWhole(0.1 * 3 * 10), isTrue);
      expect(isWhole(12.0000001), isFalse);
      expect(isWhole(12.5), isFalse);
    });

    test('isRoundingTie', () {
      expect(isRoundingTie(18.75), isTrue);
      expect(isRoundingTie(0.05), isTrue);
      expect(isRoundingTie(1875 / 100), isTrue);
      expect(isRoundingTie(18.7), isFalse);
      expect(isRoundingTie(4.5), isFalse);
      expect(isRoundingTie(12.0), isFalse);
      expect(isRoundingTie(100 / 3), isFalse);
    });
  });

  group('QuestionDraft', () {
    test('decimals is 0 for whole answers and 1 otherwise', () {
      expect(QuestionDraft(text: 't', answer: 90).decimals, 0);
      expect(QuestionDraft(text: 't', answer: 12.0).decimals, 0);
      expect(QuestionDraft(text: 't', answer: 310.8).decimals, 1);
      expect(QuestionDraft(text: 't', answer: 100 / 3).decimals, 1);
    });

    test('keeps text, answer and unit', () {
      final draft = QuestionDraft(text: 'x', answer: 60.5, unit: r'$M');
      expect(draft.text, 'x');
      expect(draft.answer, 60.5);
      expect(draft.unit, r'$M');
      expect(QuestionDraft(text: 'x', answer: 1).unit, isNull);
    });

    test('throws on a negative answer and on a rounding tie', () {
      expect(() => QuestionDraft(text: 't', answer: -1), throwsArgumentError);
      expect(
        () => QuestionDraft(text: 't', answer: 18.75),
        throwsArgumentError,
      );
      expect(() => QuestionDraft(text: 't', answer: 0.05), throwsArgumentError);
      expect(QuestionDraft(text: 't', answer: 0).answer, 0);
    });
  });

  group('Question', () {
    test('displayAnswer rounds half-up at its precision', () {
      expect(_question(100 / 3, 1).displayAnswer, '33.3');
      expect(_question(0.15, 1).displayAnswer, '0.2');
      expect(_question(310.8, 1).displayAnswer, '310.8');
      expect(_question(2 / 3, 1).displayAnswer, '0.7');
      expect(_question(0.04, 1).displayAnswer, '0.0');
    });

    test('displayAnswer groups thousands and keeps a trailing .0', () {
      expect(_question(100000, 0).displayAnswer, '100,000');
      expect(_question(3000, 0).displayAnswer, '3,000');
      expect(_question(12.0, 1).displayAnswer, '12.0');
      expect(_question(99999.9, 1).displayAnswer, '99,999.9');
      expect(_question(0, 0).displayAnswer, '0');
    });

    test('value equality on every field', () {
      expect(_question(5, 0), _question(5, 0));
      expect(_question(5, 0).hashCode, _question(5, 0).hashCode);
      expect(_question(5, 0), isNot(_question(5, 1)));
      expect(_question(5, 0), isNot(_question(6, 0)));
      const base = Question(
        categoryId: 'a',
        templateId: 'a.t',
        level: DifficultyLevel.l2,
        text: 'q',
        answer: 1,
        decimals: 0,
        unit: '%',
      );
      const otherUnit = Question(
        categoryId: 'a',
        templateId: 'a.t',
        level: DifficultyLevel.l2,
        text: 'q',
        answer: 1,
        decimals: 0,
      );
      const otherLevel = Question(
        categoryId: 'a',
        templateId: 'a.t',
        level: DifficultyLevel.l3,
        text: 'q',
        answer: 1,
        decimals: 0,
        unit: '%',
      );
      expect(base, isNot(otherUnit));
      expect(base, isNot(otherLevel));
    });
  });

  group('CategoryDefinition templates', () {
    const withContent = CategoryDefinition(
      id: 'fake',
      name: 'Fake',
      displayOrder: 0,
      templates: [_fakeL1, _fakeL3a, _fakeL3b],
    );
    const withoutContent = CategoryDefinition(
      id: 'fake',
      name: 'Fake',
      displayOrder: 0,
    );

    test('hasContent follows the template list', () {
      expect(withContent.hasContent, isTrue);
      expect(withoutContent.hasContent, isFalse);
      expect(withoutContent.templates, isEmpty);
    });

    test('templatesAt filters by level in declaration order', () {
      expect(withContent.templatesAt(DifficultyLevel.l1), [_fakeL1]);
      expect(withContent.templatesAt(DifficultyLevel.l3), [_fakeL3a, _fakeL3b]);
      expect(withContent.templatesAt(DifficultyLevel.l5), isEmpty);
      expect(withoutContent.templatesAt(DifficultyLevel.l1), isEmpty);
    });

    test('equality ignores the templates', () {
      expect(withContent, withoutContent);
      expect(withContent.hashCode, withoutContent.hashCode);
    });

    test('a template draws through its generate tear-off', () {
      final draft = _fakeL1.generate(Random(1));
      expect(draft.text, startsWith('What is '));
      expect(draft.answer, 1);
    });
  });
}
