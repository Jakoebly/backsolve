import 'answer_mode.dart';
import 'difficulty_level.dart';
import 'difficulty_setting.dart';
import 'preset_kind.dart';
import 'session_config.dart';
import 'session_type.dart';

/// The saved settings of a quick start: the Mixed session and Weak spots
/// cards on Practice, the Mixed session card on Home (user request,
/// 2026-12-01). Session Setup's "Save settings" stores them; the card's
/// chip shows them and the card starts a session with them. Value type.
///
/// The categories are not part of them: each quick start derives its own
/// (every category, or the three weakest), and an adaptive start level
/// follows those categories' current levels rather than being frozen.
final class QuickStartSettings {
  const QuickStartSettings({
    required this.type,
    required this.fixedLevel,
    required this.answerMode,
  });

  /// Timed 60 seconds, adaptive, exact (spec Assumptions "Quick start
  /// defaults"): what a quick start uses until its settings are saved.
  static const defaults = QuickStartSettings(
    type: SessionType.timed,
    fixedLevel: null,
    answerMode: AnswerMode.exact,
  );

  /// The quick starts that have saved settings. Session Setup opened for
  /// one of them saves instead of starting.
  static const kinds = {PresetKind.all, PresetKind.weakest};

  final SessionType type;

  /// The fixed level, or `null` for adaptive difficulty.
  final DifficultyLevel? fixedLevel;

  final AnswerMode answerMode;

  /// The session these settings start over [categoryIds]; adaptive starts
  /// at [startLevel].
  SessionConfig configFor({
    required List<String> categoryIds,
    required DifficultyLevel startLevel,
    required PresetKind presetKind,
  }) {
    final fixedLevel = this.fixedLevel;
    return SessionConfig(
      type: type,
      difficulty: fixedLevel == null
          ? AdaptiveDifficultySetting(startLevel)
          : FixedDifficultySetting(fixedLevel),
      answerMode: answerMode,
      categoryIds: categoryIds,
      presetKind: presetKind,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuickStartSettings &&
          other.type == type &&
          other.fixedLevel == fixedLevel &&
          other.answerMode == answerMode;

  @override
  int get hashCode => Object.hash(type, fixedLevel, answerMode);

  @override
  String toString() =>
      'QuickStartSettings(type: $type, fixedLevel: $fixedLevel, '
      'answerMode: $answerMode)';
}
