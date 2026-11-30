import 'dart:math';

import 'package:backsolve_domain/src/categories/category_registry.dart';
import 'package:backsolve_domain/src/models/category_definition.dart';
import 'package:backsolve_domain/src/models/difficulty_level.dart';
import 'package:backsolve_domain/src/questions/question.dart';
import 'package:backsolve_domain/src/questions/question_template.dart';
import 'package:test/test.dart';

/// Content rules every registered template must hold on every draw
/// (contracts/question-templates.md, FR-015). Generic over the registry, so
/// a new template is checked the moment it is registered.

/// Draws per template.
const _draws = 1000;

/// The seed of each template's draw sequence.
const _seed = 20261129;

/// The longest question text the layout budgets for.
const _maxTextLength = 90;

/// The answer-row suffixes the question screen knows.
const _allowedUnits = {'%', r'$M', 'units', 'years', null};

/// Seeded draws per category × level for the FR-026 pool check.
const _poolDraws = 2000;

/// The fewest distinct texts a category × level may offer (FR-026).
const _minPool = 20;

/// Checks [_draws] draws of [template], registered on [category].
void _checkTemplate(CategoryDefinition category, QuestionTemplate template) {
  expect(
    template.id,
    startsWith('${category.id}.'),
    reason: 'template ids are prefixed with their category id',
  );
  expect(
    category.templatesAt(template.level),
    contains(same(template)),
    reason: '${template.id} is listed at its own level',
  );
  for (final level in DifficultyLevel.values) {
    if (level == template.level) continue;
    expect(
      category.templatesAt(level),
      isNot(contains(same(template))),
      reason: '${template.id} is listed at exactly one level',
    );
  }

  final random = Random(_seed);
  for (var i = 0; i < _draws; i++) {
    final QuestionDraft draft;
    try {
      draft = template.generate(random);
    } on ArgumentError catch (e) {
      fail('${template.id} draw $i built an invalid draft: $e');
    }
    final where = '${template.id} draw $i: "${draft.text}" → ${draft.answer}';

    expect(draft.answer, greaterThanOrEqualTo(0), reason: where);
    expect(draft.answer.isFinite, isTrue, reason: where);
    final shown = Question(
      categoryId: category.id,
      templateId: template.id,
      level: template.level,
      text: draft.text,
      answer: draft.answer,
      decimals: draft.decimals,
      unit: draft.unit,
    ).displayAnswer;
    final digits = shown.replaceAll(RegExp(r'[^0-9]'), '');
    expect(digits.length, lessThanOrEqualTo(6), reason: '$where ($shown)');

    expect(draft.text, isNotEmpty, reason: where);
    expect(draft.text.length, lessThanOrEqualTo(_maxTextLength), reason: where);
    expect(_allowedUnits, contains(draft.unit), reason: where);
  }
}

QuestionDraft _goodDraft(Random random) =>
    QuestionDraft(text: 'What is ${random.nextInt(50)}% of 200?', answer: 4);

const _goodTemplate = QuestionTemplate(
  id: 'fake.good',
  level: DifficultyLevel.l2,
  generate: _goodDraft,
);

void main() {
  group('every registered template', () {
    for (final category in categoryRegistry) {
      for (final template in category.templates) {
        test('${template.id} obeys the content rules over $_draws draws', () {
          _checkTemplate(category, template);
        });
      }
    }
  });

  // Keeps the checker itself honest, and the file non-empty while no
  // template is registered yet.
  test('the checker accepts a well-formed template', () {
    _checkTemplate(
      const CategoryDefinition(
        id: 'fake',
        name: 'Fake',
        displayOrder: 0,
        templates: [_goodTemplate],
      ),
      _goodTemplate,
    );
  });

  // FR-026: a session at one level of one category must not run dry of fresh
  // questions, so every content category × level offers ≥ 20 distinct texts.
  group('FR-026 pools', () {
    for (final category in categoryRegistry.where((c) => c.hasContent)) {
      for (final level in DifficultyLevel.values) {
        test(
          '${category.id} at ${level.name} yields ≥ $_minPool distinct texts '
          'over $_poolDraws draws',
          () {
            final templates = category.templatesAt(level);
            expect(templates, isNotEmpty);
            final random = Random(_seed);
            final texts = <String>{};
            for (var i = 0; i < _poolDraws; i++) {
              final template = templates[i % templates.length];
              texts.add(template.generate(random).text);
            }
            expect(texts.length, greaterThanOrEqualTo(_minPool));
          },
        );
      }
    }
  });
}
