import 'dart:collection';
import 'dart:math';

import '../models/category_definition.dart';
import '../models/difficulty_level.dart';
import 'question.dart';
import 'question_template.dart';

/// Draws a session's questions without repeats (FR-027, research R-06).
///
/// Each draw picks one of [categories] uniformly, then one of its templates
/// at the requested level uniformly, and generates. Templates are read only
/// through `CategoryDefinition.templatesAt`, so new content needs no change
/// here (FR-028).
final class QuestionGenerator {
  /// [categories] must be non-empty and each must have content; every
  /// registered content category has templates at all five levels.
  /// [random] is injected so tests are repeatable.
  QuestionGenerator({
    required List<CategoryDefinition> categories,
    required Random random,
    this.maxDrawAttempts = 500,
  }) : _categories = List.unmodifiable(categories),
       _random = random {
    if (categories.isEmpty) {
      throw ArgumentError.value(categories, 'categories', 'is empty');
    }
    for (final category in categories) {
      if (!category.hasContent) {
        throw ArgumentError.value(
          category.id,
          'categories',
          'has no question templates',
        );
      }
    }
    if (maxDrawAttempts < 1) {
      throw ArgumentError.value(maxDrawAttempts, 'maxDrawAttempts');
    }
  }

  /// Draws per question before the pool counts as exhausted.
  final int maxDrawAttempts;

  final List<CategoryDefinition> _categories;
  final Random _random;
  final Set<String> _shown = {};
  String? _last;

  /// The ids of the categories drawn from, in the given order.
  List<String> get categoryIds => [for (final c in _categories) c.id];

  /// Every question text returned so far (read-only, for tests).
  Set<String> get shownTexts => UnmodifiableSetView(_shown);

  /// The next question at [level].
  ///
  /// Returns a text not shown before in this session if one turns up within
  /// [maxDrawAttempts] draws. Otherwise the pool counts as exhausted and any
  /// text except the one just shown is accepted, so a question never
  /// appears twice in a row while the pool has another one.
  ///
  /// Throws a [StateError] when a category has no template at [level].
  Question next(DifficultyLevel level) {
    Question? question;
    for (var i = 0; i < maxDrawAttempts; i++) {
      final draw = _draw(level);
      if (!_shown.contains(draw.text)) {
        question = draw;
        break;
      }
    }
    if (question == null) {
      for (var i = 0; i < maxDrawAttempts; i++) {
        question = _draw(level);
        if (question.text != _last) break;
      }
    }
    final result = question!;
    _shown.add(result.text);
    _last = result.text;
    return result;
  }

  Question _draw(DifficultyLevel level) {
    final category = _categories[_random.nextInt(_categories.length)];
    final templates = category.templatesAt(level);
    if (templates.isEmpty) {
      throw StateError('${category.id} has no template at ${level.name}');
    }
    final template = templates[_random.nextInt(templates.length)];
    return _question(category, template, template.generate(_random));
  }

  static Question _question(
    CategoryDefinition category,
    QuestionTemplate template,
    QuestionDraft draft,
  ) => Question(
    categoryId: category.id,
    templateId: template.id,
    level: template.level,
    text: draft.text,
    answer: draft.answer,
    decimals: draft.decimals,
    unit: draft.unit,
  );
}
