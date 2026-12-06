import '../questions/question_template.dart';
import 'difficulty_level.dart';

/// Static content for one practice category, declared in its own file under
/// `src/categories/` and listed in the registry (Constitution III).
///
/// [templates] is the category's template registry: adding a template is one
/// new file under `src/templates/<id>/` plus one entry in that list
/// (research R-04). A category either has no templates (it shows "coming
/// soon") or at least one at every level 1–5.
class CategoryDefinition {
  /// [id] must be non-empty snake_case. Only the length can be checked in a
  /// `const` constructor; the full snake_case rule is [isSnakeCase], which
  /// the registry test enforces for every registered definition.
  const CategoryDefinition({
    required this.id,
    required this.name,
    required this.displayOrder,
    this.templates = const [],
  }) : assert(id.length > 0, 'id must not be empty'),
       assert(displayOrder >= 0, 'displayOrder must not be negative');

  /// Stable snake_case key, also used as the storage key.
  final String id;

  /// Display name, e.g. "Margins & Breakeven".
  final String name;

  /// 0-based position in the Practice grid (== index in the registry).
  final int displayOrder;

  /// The category's question templates, in declaration order. Empty for a
  /// category without content yet. Not part of equality.
  final List<QuestionTemplate> templates;

  /// Whether sessions can draw questions from this category (FR-002).
  bool get hasContent => templates.isNotEmpty;

  /// The templates at [level], in declaration order.
  List<QuestionTemplate> templatesAt(DifficultyLevel level) => [
    for (final template in templates)
      if (template.level == level) template,
  ];

  static final RegExp _snakeCase = RegExp(r'^[a-z][a-z0-9_]*$');

  /// Whether [id] is a valid category id: lowercase letters, digits and
  /// underscores, starting with a letter.
  static bool isSnakeCase(String id) => _snakeCase.hasMatch(id);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryDefinition &&
          other.id == id &&
          other.name == name &&
          other.displayOrder == displayOrder;

  @override
  int get hashCode => Object.hash(id, name, displayOrder);

  @override
  String toString() =>
      'CategoryDefinition(id: $id, name: $name, displayOrder: $displayOrder)';
}
