import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:test/test.dart';

/// A quick start's saved settings (user request, 2026-12-01).
void main() {
  const ids = ['percentages', 'growth_cagr'];

  test('the defaults are timed, adaptive and exact, the config every entry '
      'point started from before', () {
    expect(
      QuickStartSettings.defaults.configFor(
        categoryIds: ids,
        startLevel: DifficultyLevel.l3,
        presetKind: PresetKind.all,
      ),
      SessionConfig.defaultsFor(
        categoryIds: ids,
        startLevel: DifficultyLevel.l3,
        presetKind: PresetKind.all,
      ),
    );
  });

  test('adaptive starts at the given level; a fixed level ignores it', () {
    const adaptive = QuickStartSettings(
      type: SessionType.open,
      fixedLevel: null,
      answerMode: AnswerMode.estimation,
    );
    expect(
      adaptive.configFor(
        categoryIds: ids,
        startLevel: DifficultyLevel.l4,
        presetKind: PresetKind.weakest,
      ),
      SessionConfig(
        type: SessionType.open,
        difficulty: const AdaptiveDifficultySetting(DifficultyLevel.l4),
        answerMode: AnswerMode.estimation,
        categoryIds: ids,
        presetKind: PresetKind.weakest,
      ),
    );

    const fixed = QuickStartSettings(
      type: SessionType.fixedSet,
      fixedLevel: DifficultyLevel.l2,
      answerMode: AnswerMode.exact,
    );
    expect(
      fixed
          .configFor(
            categoryIds: ids,
            startLevel: DifficultyLevel.l4,
            presetKind: PresetKind.all,
          )
          .difficulty,
      const FixedDifficultySetting(DifficultyLevel.l2),
    );
  });

  test('has value equality', () {
    const a = QuickStartSettings(
      type: SessionType.fixedSet,
      fixedLevel: DifficultyLevel.l2,
      answerMode: AnswerMode.exact,
    );
    const b = QuickStartSettings(
      type: SessionType.fixedSet,
      fixedLevel: DifficultyLevel.l2,
      answerMode: AnswerMode.exact,
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(QuickStartSettings.defaults));
  });

  test('only the Mixed session and Weak spots quick starts save settings', () {
    expect(QuickStartSettings.kinds, {PresetKind.all, PresetKind.weakest});
  });
}
