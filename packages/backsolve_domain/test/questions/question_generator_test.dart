import 'dart:math';

import 'package:backsolve_domain/src/categories/category_registry.dart';
import 'package:backsolve_domain/src/models/category_definition.dart';
import 'package:backsolve_domain/src/models/difficulty_level.dart';
import 'package:backsolve_domain/src/questions/question_generator.dart';
import 'package:backsolve_domain/src/questions/question_template.dart';
import 'package:backsolve_domain/src/questions/template_helpers.dart';
import 'package:test/test.dart';

// A pool so large that no draw repeats: category choice stays uniform.
QuestionDraft _huge(Random r) =>
    QuestionDraft(text: 'Q ${r.nextInt(1 << 30)}', answer: 1);

// A pool of exactly three questions.
QuestionDraft _three(Random r) =>
    QuestionDraft(text: pick(r, const ['A', 'B', 'C']), answer: 1);

// A pool of exactly one question.
QuestionDraft _one(Random r) => QuestionDraft(text: 'Only', answer: 1);

const _hugeL1 = QuestionTemplate(
  id: 'fake.huge',
  level: DifficultyLevel.l1,
  generate: _huge,
);

CategoryDefinition _fake(String id, List<QuestionTemplate> templates) =>
    CategoryDefinition(id: id, name: id, displayOrder: 0, templates: templates);

void main() {
  final content = [
    for (final category in categoryRegistry)
      if (category.hasContent) category,
  ];

  test('SC-003: 100 seeded 20-question sessions × 15 pairs, all distinct', () {
    expect(content.map((c) => c.id), [
      'percentages',
      'growth_cagr',
      'margins_breakeven',
    ]);
    for (final category in content) {
      for (final level in DifficultyLevel.values) {
        for (var seed = 0; seed < 100; seed++) {
          final generator = QuestionGenerator(
            categories: [category],
            random: Random(seed),
          );
          final texts = <String>{};
          for (var i = 0; i < 20; i++) {
            final question = generator.next(level);
            expect(question.level, level);
            expect(question.categoryId, category.id);
            expect(question.templateId, startsWith('${category.id}.'));
            texts.add(question.text);
          }
          expect(
            texts,
            hasLength(20),
            reason: '${category.id} ${level.name} seed $seed repeated',
          );
          expect(generator.shownTexts, texts);
        }
      }
    }
  });

  test('a mixed session draws from every content category', () {
    final generator = QuestionGenerator(categories: content, random: Random(5));
    final seen = <String>{};
    for (var i = 0; i < 60; i++) {
      seen.add(generator.next(DifficultyLevel.l3).categoryId);
    }
    expect(seen, {'percentages', 'growth_cagr', 'margins_breakeven'});
  });

  test('categories are chosen uniformly (χ² sanity check)', () {
    final categories = [
      for (final id in ['a', 'b', 'c', 'd']) _fake(id, const [_hugeL1]),
    ];
    final generator = QuestionGenerator(
      categories: categories,
      random: Random(2026),
    );
    const draws = 4000;
    final counts = <String, int>{};
    for (var i = 0; i < draws; i++) {
      final id = generator.next(DifficultyLevel.l1).categoryId;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    const expected = draws / 4;
    var chiSquared = 0.0;
    for (final category in categories) {
      final observed = counts[category.id] ?? 0;
      chiSquared += (observed - expected) * (observed - expected) / expected;
    }
    // df = 3; the critical value at p = 0.001 is 16.27.
    expect(chiSquared, lessThan(16.27), reason: '$counts');
  });

  group('pool exhaustion (FR-027)', () {
    test('repeats only after all three are shown, never twice in a row', () {
      const three = QuestionTemplate(
        id: 'fake.three',
        level: DifficultyLevel.l1,
        generate: _three,
      );
      for (var seed = 0; seed < 20; seed++) {
        final generator = QuestionGenerator(
          categories: [
            _fake('fake', const [three]),
          ],
          random: Random(seed),
        );
        final first = [
          for (var i = 0; i < 3; i++) generator.next(DifficultyLevel.l1).text,
        ];
        expect(first.toSet(), {'A', 'B', 'C'}, reason: 'seed $seed');
        var last = first.last;
        for (var i = 0; i < 100; i++) {
          final text = generator.next(DifficultyLevel.l1).text;
          expect(text, isNot(last), reason: 'seed $seed draw ${i + 4}');
          last = text;
        }
      }
    });

    test('a one-question pool repeats rather than hanging', () {
      const one = QuestionTemplate(
        id: 'fake.one',
        level: DifficultyLevel.l1,
        generate: _one,
      );
      final generator = QuestionGenerator(
        categories: [
          _fake('fake', const [one]),
        ],
        random: Random(1),
        maxDrawAttempts: 10,
      );
      expect(generator.next(DifficultyLevel.l1).text, 'Only');
      expect(generator.next(DifficultyLevel.l1).text, 'Only');
    });
  });

  group('guards', () {
    test('no categories, or one without content, is rejected', () {
      expect(
        () => QuestionGenerator(categories: const [], random: Random(1)),
        throwsArgumentError,
      );
      expect(
        () => QuestionGenerator(
          categories: [findCategoryDefinition('big_numbers')!],
          random: Random(1),
        ),
        throwsArgumentError,
      );
    });

    test('a category without a template at the level is a StateError', () {
      final generator = QuestionGenerator(
        categories: [
          _fake('fake', const [_hugeL1]),
        ],
        random: Random(1),
      );
      expect(() => generator.next(DifficultyLevel.l2), throwsStateError);
    });

    test('shownTexts is read-only and categoryIds keeps the order', () {
      final generator = QuestionGenerator(
        categories: [content[2], content[0]],
        random: Random(1),
      );
      generator.next(DifficultyLevel.l1);
      expect(generator.shownTexts, hasLength(1));
      expect(() => generator.shownTexts.add('x'), throwsUnsupportedError);
      expect(generator.categoryIds, ['margins_breakeven', 'percentages']);
    });
  });

  test('the same seed draws the same questions', () {
    List<String> draw(int seed) {
      final generator = QuestionGenerator(
        categories: content,
        random: Random(seed),
      );
      return [
        for (var i = 0; i < 10; i++) generator.next(DifficultyLevel.l4).text,
      ];
    }

    expect(draw(9), draw(9));
    expect(draw(9), isNot(draw(10)));
  });
}
