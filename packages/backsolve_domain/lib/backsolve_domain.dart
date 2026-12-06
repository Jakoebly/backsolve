/// Backsolve domain layer: pure Dart, no Flutter imports.
///
/// Source folders under `src/`:
/// - `models/`     — enums, value types, and the `Category` / `Session` records
/// - `categories/` — one `CategoryDefinition` per file plus the registry
/// - `templates/`  — one question template per file, reached only through
///                   the categories' `templates` lists (not exported)
/// - `questions/`  — question model, drawing, typing rules and judging
/// - `difficulty/` — the level time targets and the adaptive level rule
/// - `session/`    — the live session snapshot, its engine and stopwatch
/// - `stats/`      — calendar helpers, level rounding, derived statistics
/// - `format/`     — the spec's exact display strings
library;

export 'src/models/answer_mode.dart';
export 'src/models/category.dart';
export 'src/models/category_definition.dart';
export 'src/models/difficulty_level.dart';
export 'src/models/difficulty_setting.dart';
export 'src/models/preset_kind.dart';
export 'src/models/quick_start_settings.dart';
export 'src/models/session.dart';
export 'src/models/session_config.dart';
export 'src/models/session_preset.dart';
export 'src/models/session_result.dart';
export 'src/models/session_type.dart';

// The registry imports the per-category files itself; nothing outside the
// domain needs the individual `<name>Category` symbols (Constitution III).
export 'src/categories/category_registry.dart';

// Questions and sessions (feature 003). `questions/template_helpers.dart`
// and the template files stay internal: templates are reached through
// `CategoryDefinition.templates`.
export 'src/questions/question_template.dart';
export 'src/questions/question.dart';
export 'src/questions/question_generator.dart';
export 'src/questions/answer_entry.dart';
export 'src/questions/judging.dart';
export 'src/difficulty/level_time_targets.dart';
export 'src/difficulty/level_rule.dart';
export 'src/session/live_session.dart';
export 'src/session/session_engine.dart';
export 'src/session/pausable_stopwatch.dart';

export 'src/format/formatters.dart';
export 'src/format/session_format.dart';
export 'src/stats/calendar.dart';
export 'src/stats/levels.dart';
export 'src/stats/home_stats.dart';
export 'src/stats/streak.dart';
export 'src/stats/weakest_categories.dart';
export 'src/stats/weekly_summary.dart';
