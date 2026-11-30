/// Route names and paths of the single declared route table
/// (contracts/routes.md, Constitution V). Screens navigate only via
/// `context.goNamed` / `context.pushNamed` with these names.
abstract final class AppRoutes {
  static const String home = 'home';
  static const String practice = 'practice';
  static const String sessionSetup = 'sessionSetup';

  /// The question screen; its `SessionConfig` travels as [SessionParams].
  static const String session = 'session';

  /// The "Session complete." placeholder.
  static const String sessionEnd = 'sessionEnd';

  static const String homePath = '/';
  static const String practicePath = '/practice';
  static const String sessionSetupPath = '/session-setup';
  static const String sessionPath = '/session';
  static const String sessionEndPath = '/session-end';
}

/// Query parameter keys of the `sessionSetup` route.
abstract final class SessionSetupParams {
  /// `category` | `all` | `weakest` | `custom` (a `PresetKind` name).
  static const String mode = 'mode';

  /// A registry id; required when [mode] is `category`.
  static const String category = 'category';
}

/// Query parameter keys of the `session` route: a whole `SessionConfig`
/// (feature 003 contracts/routes.md). Encoded and decoded only by
/// `SessionRouteParams`.
abstract final class SessionParams {
  /// `timed` | `fixedSet` | `open` (a `SessionType` name).
  static const String type = 'type';

  /// `adaptive` | `fixed`.
  static const String difficulty = 'difficulty';

  /// `1`–`5`: the adaptive start level or the fixed level.
  static const String level = 'level';

  /// `exact` | `estimation` (an `AnswerMode` name).
  static const String answers = 'answers';

  /// Comma-separated registry ids, in display order, without duplicates.
  static const String categories = 'categories';

  /// `category` | `all` | `weakest` | `custom` (a `PresetKind` name).
  static const String preset = 'preset';
}
