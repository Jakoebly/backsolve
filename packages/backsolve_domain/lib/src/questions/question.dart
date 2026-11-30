import '../models/difficulty_level.dart';
import 'template_helpers.dart';

/// A question on screen: a template's draft plus where it came from
/// (data-model.md §2). Built by the question generator.
final class Question {
  const Question({
    required this.categoryId,
    required this.templateId,
    required this.level,
    required this.text,
    required this.answer,
    required this.decimals,
    this.unit,
  });

  /// The content category it was drawn from.
  final String categoryId;

  /// The template that drew it, for tests and debugging.
  final String templateId;

  /// Its own level, shown as "LEVEL n" (FR-010, FR-032).
  final DifficultyLevel level;

  /// The question text; the identity used for no-repeat (FR-027).
  final String text;

  /// The exact, unrounded expected answer.
  final double answer;

  /// The displayed precision, 0 or 1.
  final int decimals;

  /// The answer-row suffix, or `null` for none.
  final String? unit;

  /// [answer] rounded half-up at [decimals], thousands grouped:
  /// `33.333…` → `33.3`, `3000` → `3,000`, `12.0` with one decimal → `12.0`.
  String get displayAnswer {
    var factor = 1;
    for (var i = 0; i < decimals; i++) {
      factor *= 10;
    }
    // The epsilon keeps half-up exact for binary-float neighbours of a half,
    // e.g. 0.15 * 10 == 1.4999999999999998.
    final scaled = (answer * factor + 0.5 + 1e-9).floor();
    final whole = groupThousands(scaled ~/ factor);
    if (decimals == 0) return whole;
    final fraction = (scaled % factor).toString().padLeft(decimals, '0');
    return '$whole.$fraction';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Question &&
          other.categoryId == categoryId &&
          other.templateId == templateId &&
          other.level == level &&
          other.text == text &&
          other.answer == answer &&
          other.decimals == decimals &&
          other.unit == unit;

  @override
  int get hashCode =>
      Object.hash(categoryId, templateId, level, text, answer, decimals, unit);

  @override
  String toString() => 'Question($templateId, "$text", $displayAnswer $unit)';
}
