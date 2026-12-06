import 'package:backsolve_domain/src/difficulty/level_rule.dart';
import 'package:backsolve_domain/src/difficulty/level_time_targets.dart';
import 'package:backsolve_domain/src/models/difficulty_level.dart';
import 'package:backsolve_domain/src/models/difficulty_setting.dart';
import 'package:test/test.dart';

/// A scripted answer: right or wrong, and how long it took.
typedef _Answer = ({bool correct, Duration elapsed});

_Answer _fast() => (correct: true, elapsed: const Duration(seconds: 5));
_Answer _slow() => (correct: true, elapsed: const Duration(seconds: 40));
_Answer _wrong() => (correct: false, elapsed: const Duration(seconds: 5));
_Answer _correctIn(Duration elapsed) => (correct: true, elapsed: elapsed);

/// The state after each of [answers], starting from `rule.start`.
List<LevelState> _run(LevelRule rule, List<_Answer> answers) {
  var state = rule.start;
  return [
    for (final answer in answers)
      state = rule.next(
        state,
        correct: answer.correct,
        elapsed: answer.elapsed,
      ),
  ];
}

/// The level number after each of [answers].
List<int> _levels(LevelRule rule, List<_Answer> answers) => [
  for (final state in _run(rule, answers)) state.level.number,
];

LevelRule _adaptive(int start) => LevelRule.from(
  AdaptiveDifficultySetting(DifficultyLevel.fromNumber(start)),
);

void main() {
  test('FR-031: the five time targets are pinned in one place', () {
    expect(levelTimeTargets, {
      DifficultyLevel.l1: const Duration(seconds: 10),
      DifficultyLevel.l2: const Duration(seconds: 15),
      DifficultyLevel.l3: const Duration(seconds: 20),
      DifficultyLevel.l4: const Duration(seconds: 25),
      DifficultyLevel.l5: const Duration(seconds: 30),
    });
  });

  group('LevelRule.from', () {
    test('adaptive starts at the start level with no streak', () {
      final rule = _adaptive(3);
      expect(rule, isA<AdaptiveLevelRule>());
      expect(rule.start, const LevelState(DifficultyLevel.l3, 0));
    });

    test('fixed starts at its level', () {
      final rule = LevelRule.from(
        const FixedDifficultySetting(DifficultyLevel.l2),
      );
      expect(rule, isA<FixedLevelRule>());
      expect(rule.start, const LevelState(DifficultyLevel.l2, 0));
    });
  });

  group('adaptive (research R-03, SC-004)', () {
    test('three fast correct answers move up one, then the streak resets', () {
      expect(_run(_adaptive(3), [_fast(), _fast(), _fast()]), const [
        LevelState(DifficultyLevel.l3, 1),
        LevelState(DifficultyLevel.l3, 2),
        LevelState(DifficultyLevel.l4, 0),
      ]);
    });

    test('a slow correct answer keeps the level and resets the streak', () {
      expect(
        _levels(_adaptive(3), [
          _fast(),
          _fast(),
          _slow(),
          _fast(),
          _fast(),
          _fast(),
        ]),
        [3, 3, 3, 3, 3, 4],
      );
      expect(
        _run(_adaptive(3), [_fast(), _fast(), _slow()]).last,
        const LevelState(DifficultyLevel.l3, 0),
      );
    });

    test('a wrong answer moves down one and resets the streak', () {
      expect(
        _run(_adaptive(3), [_fast(), _fast(), _wrong()]).last,
        const LevelState(DifficultyLevel.l2, 0),
      );
      expect(_levels(_adaptive(4), [_wrong(), _wrong()]), [3, 2]);
    });

    test('at L5 the level stays, and the streak still resets', () {
      final states = _run(_adaptive(5), [
        _fast(),
        _fast(),
        _fast(),
        _fast(),
        _fast(),
      ]);
      expect(states.map((s) => s.level), everyElement(DifficultyLevel.l5));
      expect(states.map((s) => s.streak), [1, 2, 0, 1, 2]);
    });

    test('at L1 a wrong answer stays at L1 with no streak', () {
      expect(_run(_adaptive(1), [_fast(), _fast(), _wrong()]), const [
        LevelState(DifficultyLevel.l1, 1),
        LevelState(DifficultyLevel.l1, 2),
        LevelState(DifficultyLevel.l1, 0),
      ]);
    });

    test('the target is inclusive: exactly 20.000 s at L3 counts as fast', () {
      const exactly = Duration(seconds: 20);
      const over = Duration(seconds: 20, microseconds: 1);
      expect(
        _levels(_adaptive(3), [
          _correctIn(exactly),
          _correctIn(exactly),
          _correctIn(exactly),
        ]),
        [3, 3, 4],
      );
      expect(
        _run(_adaptive(3), [_correctIn(exactly), _correctIn(over)]).last,
        const LevelState(DifficultyLevel.l3, 0),
      );
    });

    test('each answer is timed against the level it was answered at', () {
      // 12 s is fast at L3 (20 s) and L2 (15 s) but slow at L1 (10 s).
      const twelve = Duration(seconds: 12);
      expect(
        _run(_adaptive(1), [_correctIn(twelve)]).last,
        const LevelState(DifficultyLevel.l1, 0),
      );
      expect(
        _run(_adaptive(2), [_correctIn(twelve)]).last,
        const LevelState(DifficultyLevel.l2, 1),
      );
      // 22 s is slow at L3 but fast once the session reached L4 (25 s).
      const twentyTwo = Duration(seconds: 22);
      expect(
        _levels(_adaptive(3), [
          _correctIn(twentyTwo),
          _fast(),
          _fast(),
          _fast(),
          _correctIn(twentyTwo),
          _correctIn(twentyTwo),
          _correctIn(twentyTwo),
        ]),
        [3, 3, 3, 4, 4, 4, 5],
      );
    });

    test('a scripted session follows every rule', () {
      final script = [
        _fast(), _fast(), _fast(), // L2 → L3
        _wrong(), //                  L3 → L2
        _fast(), _slow(), //          slow resets
        _fast(), _fast(), _fast(), // L2 → L3
        _fast(), _fast(), _fast(), // L3 → L4
        _fast(), _fast(), _fast(), // L4 → L5
        _fast(), _fast(), _fast(), // stays L5
        _wrong(), _wrong(), _wrong(), _wrong(), _wrong(), // down to L1
      ];
      expect(_levels(_adaptive(2), script), [
        2, 2, 3, //
        2, //
        2, 2, //
        2, 2, 3, //
        3, 3, 4, //
        4, 4, 5, //
        5, 5, 5, //
        4, 3, 2, 1, 1,
      ]);
    });
  });

  group('fixed', () {
    test('a fixed L2 session never moves', () {
      final rule = LevelRule.from(
        const FixedDifficultySetting(DifficultyLevel.l2),
      );
      final states = _run(rule, [
        _fast(),
        _fast(),
        _fast(),
        _fast(),
        _wrong(),
        _wrong(),
        _slow(),
      ]);
      expect(states, everyElement(const LevelState(DifficultyLevel.l2, 0)));
    });
  });

  test('LevelState has value equality', () {
    expect(
      const LevelState(DifficultyLevel.l3, 1),
      LevelState(DifficultyLevel.fromNumber(3), 1),
    );
    expect(
      const LevelState(DifficultyLevel.l3, 1),
      isNot(const LevelState(DifficultyLevel.l3, 2)),
    );
  });
}
