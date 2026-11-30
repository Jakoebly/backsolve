import '../models/difficulty_level.dart';
import '../models/difficulty_setting.dart';
import 'level_time_targets.dart';

/// Where a session stands on the difficulty ladder: the [level] the next
/// question is drawn at, and the [streak] of qualifying answers (correct
/// and within the level's time target) toward moving up, 0–2.
final class LevelState {
  const LevelState(this.level, this.streak);

  final DifficultyLevel level;
  final int streak;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LevelState && other.level == level && other.streak == streak;

  @override
  int get hashCode => Object.hash(level, streak);

  @override
  String toString() => 'LevelState(${level.name}, streak: $streak)';
}

/// How a session's level moves after each answer (FR-029–FR-032).
sealed class LevelRule {
  /// The rule for a session configured with [setting].
  factory LevelRule.from(DifficultySetting setting) => switch (setting) {
    AdaptiveDifficultySetting(:final startLevel) => AdaptiveLevelRule(
      startLevel,
    ),
    FixedDifficultySetting(:final level) => FixedLevelRule(level),
  };

  /// The state before the first answer.
  LevelState get start;

  /// The state after an answer at `state.level` that was [correct] and took
  /// [elapsed] answering time. The new level applies from the next question
  /// on; the question on screen keeps its own (FR-032).
  LevelState next(
    LevelState state, {
    required bool correct,
    required Duration elapsed,
  });
}

/// The adaptive rule (research R-03):
///
/// | Answer at level L                         | Next level      | Streak      |
/// |-------------------------------------------|-----------------|-------------|
/// | correct, within target, third in a row    | min(L + 1, 5)   | 0, even at 5|
/// | correct, within target, streak below 3    | L               | +1          |
/// | correct but slower than the target        | L               | 0           |
/// | wrong                                     | max(L − 1, 1)   | 0           |
///
/// "Within the target" is inclusive: exactly 20.000 s at L3 counts.
final class AdaptiveLevelRule implements LevelRule {
  const AdaptiveLevelRule(this.startLevel);

  /// Qualifying answers in a row that move the level up (FR-030).
  static const int streakToMoveUp = 3;

  final DifficultyLevel startLevel;

  @override
  LevelState get start => LevelState(startLevel, 0);

  @override
  LevelState next(
    LevelState state, {
    required bool correct,
    required Duration elapsed,
  }) {
    final level = state.level;
    if (!correct) return LevelState(_step(level, -1), 0);
    if (elapsed > levelTimeTargets[level]!) return LevelState(level, 0);
    final streak = state.streak + 1;
    if (streak < streakToMoveUp) return LevelState(level, streak);
    // Every change resets the run, and so does reaching it at L5 (R-03).
    return LevelState(_step(level, 1), 0);
  }

  static DifficultyLevel _step(DifficultyLevel level, int by) {
    final index = (level.index + by).clamp(
      0,
      DifficultyLevel.values.length - 1,
    );
    return DifficultyLevel.values[index];
  }
}

/// A fixed-level session: every question is drawn at [level] (FR-029).
final class FixedLevelRule implements LevelRule {
  const FixedLevelRule(this.level);

  final DifficultyLevel level;

  @override
  LevelState get start => LevelState(level, 0);

  @override
  LevelState next(
    LevelState state, {
    required bool correct,
    required Duration elapsed,
  }) => state;
}
