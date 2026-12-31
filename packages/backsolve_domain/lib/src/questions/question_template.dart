import 'dart:math';

import '../models/difficulty_level.dart';
import 'template_helpers.dart';

/// One question template: fixed wording with placeholder numbers, at exactly
/// one difficulty level (FR-025, research R-04).
///
/// Each template lives in its own file under
/// `src/templates/<categoryId>/l<level>_<name>.dart` and is registered by
/// adding it to its category's `templates:` list (Constitution III). The
/// approved wording of every template is in `docs/question_templates.md`.
final class QuestionTemplate {
  const QuestionTemplate({
    required this.id,
    required this.level,
    required this.generate,
  });

  /// Unique across the registry: `<categoryId>.<snake_name>`.
  final String id;

  /// The one level this template is drawn at.
  final DifficultyLevel level;

  /// Draws one question. A top-level function tear-off, so the template is
  /// `const`. Deterministic for a given [Random] state; it redraws until the
  /// row's constraints hold, so the returned draft is never a rounding tie,
  /// never negative and fits six digits at its precision.
  final QuestionDraft Function(Random random) generate;

  @override
  String toString() => 'QuestionTemplate($id, ${level.name})';
}

/// What a template returns: the filled-in text and the exact answer.
final class QuestionDraft {
  /// Throws an [ArgumentError] when [answer] is negative or a rounding tie at
  /// its derived precision (research R-05); templates redraw before they
  /// construct a draft, so this only fires on a template bug.
  QuestionDraft({required this.text, required this.answer, this.unit}) {
    if (answer.isNaN || answer < 0) {
      throw ArgumentError.value(answer, 'answer', 'must not be negative');
    }
    if (isRoundingTie(answer)) {
      throw ArgumentError.value(answer, 'answer', 'is a rounding tie');
    }
  }

  /// The question as shown, numbers grouped with commas (`$1,240`).
  final String text;

  /// The exact, unrounded expected answer.
  final double answer;

  /// The answer-row suffix: `%`, `$`, `$K`, `$M`, `units`, `years`, or `null`
  /// for none.
  final String? unit;

  /// The displayed precision: 0 when [answer] is whole, else 1 (R-05).
  int get decimals => isWhole(answer) ? 0 : 1;

  @override
  String toString() => 'QuestionDraft("$text", $answer, $unit)';
}
