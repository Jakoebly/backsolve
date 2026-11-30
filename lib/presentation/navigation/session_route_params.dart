import 'package:backsolve_domain/backsolve_domain.dart';

import 'app_routes.dart';

/// The codec between a [SessionConfig] and the `session` route's query
/// parameters (feature 003 contracts/routes.md, research R-08).
abstract final class SessionRouteParams {
  static const String _adaptive = 'adaptive';
  static const String _fixed = 'fixed';

  /// [config] as query parameters; [decode] turns them back into an equal
  /// config.
  static Map<String, String> encode(SessionConfig config) {
    final (kind, level) = switch (config.difficulty) {
      AdaptiveDifficultySetting(:final startLevel) => (_adaptive, startLevel),
      FixedDifficultySetting(:final level) => (_fixed, level),
    };
    return {
      SessionParams.type: config.type.name,
      SessionParams.difficulty: kind,
      SessionParams.level: '${level.number}',
      SessionParams.answers: config.answerMode.name,
      SessionParams.categories: config.categoryIds.join(','),
      SessionParams.preset: config.presetKind.name,
    };
  }

  /// The config in [query], or `null` when any value is missing, unknown or
  /// malformed, or `categories` names an id that is not registered, repeats
  /// one, or breaks display order. Extra keys are ignored. A registered
  /// category without content is valid here: whether a session can start is
  /// decided before navigating (`launchSession`).
  static SessionConfig? decode(Map<String, String> query) {
    final type = _byName(SessionType.values, query[SessionParams.type]);
    final answerMode = _byName(AnswerMode.values, query[SessionParams.answers]);
    final presetKind = _byName(PresetKind.values, query[SessionParams.preset]);
    final level = _level(query[SessionParams.level]);
    final categoryIds = _categoryIds(query[SessionParams.categories]);
    if (type == null ||
        answerMode == null ||
        presetKind == null ||
        level == null ||
        categoryIds == null) {
      return null;
    }
    final DifficultySetting difficulty;
    switch (query[SessionParams.difficulty]) {
      case _adaptive:
        difficulty = AdaptiveDifficultySetting(level);
      case _fixed:
        difficulty = FixedDifficultySetting(level);
      default:
        return null;
    }
    return SessionConfig(
      type: type,
      difficulty: difficulty,
      answerMode: answerMode,
      categoryIds: categoryIds,
      presetKind: presetKind,
    );
  }

  static T? _byName<T extends Enum>(List<T> values, String? name) =>
      name == null ? null : values.asNameMap()[name];

  /// Exactly `1`…`5`: no sign, no leading zero, no spaces.
  static DifficultyLevel? _level(String? raw) {
    for (final level in DifficultyLevel.values) {
      if (raw == '${level.number}') return level;
    }
    return null;
  }

  /// Registered ids in strictly increasing display order (which also rules
  /// out duplicates); `null` for anything else, including an empty list.
  static List<String>? _categoryIds(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final ids = raw.split(',');
    var lastOrder = -1;
    for (final id in ids) {
      final definition = findCategoryDefinition(id);
      if (definition == null || definition.displayOrder <= lastOrder) {
        return null;
      }
      lastOrder = definition.displayOrder;
    }
    return ids;
  }
}
