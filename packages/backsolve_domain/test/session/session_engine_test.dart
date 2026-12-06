import 'dart:math';

import 'package:backsolve_domain/src/categories/category_registry.dart';
import 'package:backsolve_domain/src/difficulty/level_rule.dart';
import 'package:backsolve_domain/src/models/answer_mode.dart';
import 'package:backsolve_domain/src/models/difficulty_level.dart';
import 'package:backsolve_domain/src/models/difficulty_setting.dart';
import 'package:backsolve_domain/src/models/preset_kind.dart';
import 'package:backsolve_domain/src/models/session_config.dart';
import 'package:backsolve_domain/src/models/session_type.dart';
import 'package:backsolve_domain/src/questions/answer_entry.dart';
import 'package:backsolve_domain/src/questions/question_generator.dart';
import 'package:backsolve_domain/src/session/live_session.dart';
import 'package:backsolve_domain/src/session/session_engine.dart';
import 'package:test/test.dart';

const _fast = Duration(seconds: 4);

SessionConfig _config(
  SessionType type, {
  DifficultySetting difficulty = const FixedDifficultySetting(
    DifficultyLevel.l2,
  ),
  AnswerMode mode = AnswerMode.exact,
  List<String> categories = const ['percentages'],
}) => SessionConfig(
  type: type,
  difficulty: difficulty,
  answerMode: mode,
  categoryIds: categories,
  presetKind: categories.length == 1 ? PresetKind.category : PresetKind.all,
);

/// An engine over the real content of [config]'s categories.
SessionEngine _engine(SessionConfig config, {int seed = 1}) => SessionEngine(
  config: config,
  generator: QuestionGenerator(
    categories: [
      for (final id in contentCategoryIds(config.categoryIds))
        findCategoryDefinition(id)!,
    ],
    random: Random(seed),
  ),
);

KeypadKey _key(String c) => c == '.'
    ? KeypadKey.decimalPoint
    : KeypadKey.values.firstWhere((k) => k.digit == int.parse(c));

LiveSession _typeText(SessionEngine engine, LiveSession s, String text) {
  for (final c in text.split('')) {
    s = engine.press(s, _key(c));
  }
  return s;
}

/// The shown answer as it would be typed: no commas.
String _right(LiveSession s) => s.question.displayAnswer.replaceAll(',', '');

/// A value far from any answer, wrong in both modes.
String _wrong(LiveSession s) => s.question.answer < 1000 ? '99999' : '1';

/// Types [correct] ? the right : a wrong answer and submits it.
LiveSession _answer(
  SessionEngine engine,
  LiveSession s, {
  required bool correct,
  Duration elapsed = _fast,
}) {
  s = _typeText(engine, s, correct ? _right(s) : _wrong(s));
  return engine.submit(s, elapsed: elapsed);
}

void main() {
  group('start', () {
    test('the first question, ready to answer', () {
      final config = _config(
        SessionType.fixedSet,
        difficulty: const AdaptiveDifficultySetting(DifficultyLevel.l3),
      );
      final s = _engine(config).start();
      expect(s.config, config);
      expect(s.phase, SessionPhase.answering);
      expect(s.endReason, isNull);
      expect(s.questionNumber, 1);
      expect(s.question.level, DifficultyLevel.l3);
      expect(s.question.categoryId, 'percentages');
      expect(s.entry, const AnswerEntry.empty());
      expect(s.judgement, isNull);
      expect(s.answeredCount, 0);
      expect(s.correctCount, 0);
      expect(s.recentOutcomes, isEmpty);
      expect(s.levelState, const LevelState(DifficultyLevel.l3, 0));
      expect(s.answeringTimeUsed, Duration.zero);
      expect(s.primaryLabel, 'Submit');
      expect(s.canSubmit, isFalse);
      expect(s.fixedProgress, 0);
    });

    test('questions come only from the configured content categories', () {
      final config = _config(
        SessionType.open,
        categories: const ['percentages', 'big_numbers', 'growth_cagr'],
      );
      final engine = _engine(config, seed: 3);
      var s = engine.start();
      expect(s.contentCategoryIds, ['percentages', 'growth_cagr']);
      expect(s.config.categoryIds, hasLength(3));
      final drawn = <String>{};
      for (var i = 0; i < 40; i++) {
        drawn.add(s.question.categoryId);
        s = engine.advance(_answer(engine, s, correct: true));
      }
      expect(drawn, {'percentages', 'growth_cagr'});
    });

    test('the type getters follow the config', () {
      final timed = _engine(_config(SessionType.timed)).start();
      final fixed = _engine(_config(SessionType.fixedSet)).start();
      final open = _engine(_config(SessionType.open)).start();
      expect(
        [timed.isTimed, timed.isFixedSet, timed.isOpen],
        [true, false, false],
      );
      expect(
        [fixed.isTimed, fixed.isFixedSet, fixed.isOpen],
        [false, true, false],
      );
      expect(
        [open.isTimed, open.isFixedSet, open.isOpen],
        [false, false, true],
      );
    });
  });

  group('typing', () {
    test('keys change the entry only while answering', () {
      final engine = _engine(_config(SessionType.open));
      var s = engine.start();
      s = engine.press(s, KeypadKey.digit4);
      expect(s.entry.text, '4');
      expect(s.canSubmit, isTrue);
      final feedback = engine.submit(s, elapsed: _fast);
      expect(engine.press(feedback, KeypadKey.digit1), same(feedback));
    });

    test('a key that changes nothing returns the same snapshot', () {
      final engine = _engine(_config(SessionType.open));
      final s = engine.start();
      expect(engine.press(s, KeypadKey.backspace), same(s));
    });
  });

  group('fixed set', () {
    test('20 questions, then Finish ends the session', () {
      final engine = _engine(_config(SessionType.fixedSet), seed: 8);
      var s = engine.start();
      final texts = <String>{};
      for (var n = 1; n <= 20; n++) {
        expect(s.phase, SessionPhase.answering);
        expect(s.questionNumber, n);
        expect(s.answeredCount, n - 1, reason: 'counts wait for Submit');
        expect(s.primaryLabel, 'Submit');
        texts.add(s.question.text);

        s = _answer(engine, s, correct: n.isEven);
        expect(s.phase, SessionPhase.feedback);
        expect(s.questionNumber, n, reason: 'n waits for the next question');
        expect(s.answeredCount, n, reason: 'the bar moves on Submit');
        expect(s.fixedProgress, n / 20);
        expect(s.correctCount, n ~/ 2);
        expect(s.isLastFixedQuestion, n == 20);
        expect(s.primaryLabel, n == 20 ? 'Finish' : 'Next question');

        s = engine.advance(s);
        if (n < 20) {
          expect(s.questionNumber, n + 1);
          expect(s.entry, const AnswerEntry.empty());
          expect(s.judgement, isNull);
        }
      }
      expect(s.phase, SessionPhase.ended);
      expect(s.endReason, EndReason.finished);
      expect(s.answeredCount, 20);
      expect(texts, hasLength(20), reason: 'no question repeats');
    });

    test('the judgement records the answer and its verdict', () {
      final engine = _engine(_config(SessionType.fixedSet));
      var s = engine.start();
      final question = s.question;
      s = _answer(
        engine,
        s,
        correct: true,
        elapsed: const Duration(seconds: 9),
      );
      expect(s.judgement!.correct, isTrue);
      expect(s.judgement!.question, question);
      expect(s.judgement!.typed, _right(s));
      expect(s.judgement!.elapsed, const Duration(seconds: 9));
      expect(s.entry.text, _right(s), reason: 'the entry is frozen');

      s = engine.advance(s);
      final wrongText = _wrong(s);
      s = _answer(engine, s, correct: false);
      expect(s.judgement!.correct, isFalse);
      expect(s.judgement!.typed, wrongText);
      expect(s.correctCount, 1);
    });

    test('Estimation judges within ±2 % of the unrounded answer', () {
      final engine = _engine(
        _config(SessionType.fixedSet, mode: AnswerMode.estimation),
      );
      var s = engine.start();
      final near = (s.question.answer * 1.015).toStringAsFixed(2);
      s = engine.submit(_typeText(engine, s, near), elapsed: _fast);
      expect(s.judgement!.correct, isTrue, reason: '$near for ${s.question}');
    });
  });

  group('timed', () {
    test('remaining = 60 s − used − current, never negative', () {
      final engine = _engine(_config(SessionType.timed));
      var s = engine.start();
      expect(
        engine.remaining(s, currentElapsed: Duration.zero),
        const Duration(seconds: 60),
      );
      expect(
        engine.remaining(s, currentElapsed: const Duration(seconds: 5)),
        const Duration(seconds: 55),
      );

      s = _answer(
        engine,
        s,
        correct: true,
        elapsed: const Duration(seconds: 7),
      );
      expect(s.answeringTimeUsed, const Duration(seconds: 7));
      expect(
        engine.remaining(s, currentElapsed: const Duration(seconds: 30)),
        const Duration(seconds: 53),
        reason: 'feedback: the question is already counted, the clock waits',
      );

      s = engine.advance(s);
      expect(
        engine.remaining(s, currentElapsed: const Duration(seconds: 3)),
        const Duration(seconds: 50),
      );
      expect(
        engine.remaining(s, currentElapsed: const Duration(seconds: 99)),
        Duration.zero,
      );
    });

    test('expire only while answering, and it discards the entry', () {
      final engine = _engine(_config(SessionType.timed));
      var s = engine.start();
      final feedback = _answer(engine, s, correct: true);
      expect(engine.expire(feedback), same(feedback));

      s = _typeText(engine, engine.advance(feedback), '12');
      expect(s.entry.text, '12');
      final ended = engine.expire(s);
      expect(ended.phase, SessionPhase.ended);
      expect(ended.endReason, EndReason.timeUp);
      expect(ended.entry, const AnswerEntry.empty());
      expect(ended.judgement, isNull);
      expect(ended.answeredCount, 1, reason: 'the typed answer is not judged');
      expect(
        engine.remaining(ended, currentElapsed: Duration.zero),
        Duration.zero,
      );
      expect(engine.expire(ended), same(ended));
    });

    test('Submit after the clock ran out expires instead (the clock wins)', () {
      final engine = _engine(_config(SessionType.timed));
      var s = engine.start();
      s = _answer(
        engine,
        s,
        correct: true,
        elapsed: const Duration(seconds: 50),
      );
      s = _typeText(engine, engine.advance(s), _right(s));
      final late = engine.submit(s, elapsed: const Duration(seconds: 10));
      expect(late.phase, SessionPhase.ended);
      expect(late.endReason, EndReason.timeUp);
      expect(late.answeredCount, 1);

      final inTime = engine.submit(
        s,
        elapsed: const Duration(seconds: 9, milliseconds: 999),
      );
      expect(inTime.phase, SessionPhase.feedback);
      expect(inTime.answeredCount, 2);
    });

    test('a timed session does not finish after 20 answers', () {
      final engine = _engine(_config(SessionType.timed));
      var s = engine.start();
      for (var i = 0; i < 25; i++) {
        s = _answer(
          engine,
          s,
          correct: true,
          elapsed: const Duration(seconds: 1),
        );
        expect(s.primaryLabel, 'Next question');
        s = engine.advance(s);
        expect(s.phase, SessionPhase.answering);
      }
      expect(s.questionNumber, 26);
    });

    test('expire does nothing to fixed or open sessions', () {
      for (final type in [SessionType.fixedSet, SessionType.open]) {
        final s = _engine(_config(type)).start();
        expect(_engine(_config(type)).expire(s), same(s));
      }
    });

    test('only a timed session has a clock', () {
      final engine = _engine(_config(SessionType.open));
      expect(
        () => engine.remaining(engine.start(), currentElapsed: Duration.zero),
        throwsStateError,
      );
    });
  });

  group('open', () {
    test('a rolling window of the last 10 outcomes, oldest first', () {
      final engine = _engine(_config(SessionType.open), seed: 4);
      var s = engine.start();
      final script = [
        true, true, false, true, false, false, //
        true, true, true, false, true, false,
      ];
      for (var i = 0; i < script.length; i++) {
        expect(s.questionNumber, i + 1);
        s = _answer(engine, s, correct: script[i]);
        final start = i + 1 > 10 ? i + 1 - 10 : 0;
        expect(s.recentOutcomes, script.sublist(start, i + 1));
        expect(s.correctCount, script.take(i + 1).where((c) => c).length);
        expect(s.questionNumber, i + 1, reason: 'n waits for Next question');
        s = engine.advance(s);
      }
      expect(s.recentOutcomes, hasLength(10));
      expect(s.questionNumber, 13);
    });

    test('it never ends by itself, only through end', () {
      final engine = _engine(_config(SessionType.open));
      var s = engine.start();
      for (var i = 0; i < 30; i++) {
        s = _answer(engine, s, correct: i.isOdd);
        expect(s.primaryLabel, 'Next question');
        s = engine.advance(s);
        expect(s.phase, SessionPhase.answering);
      }
      final ended = engine.end(s);
      expect(ended.phase, SessionPhase.ended);
      expect(ended.endReason, EndReason.userEnded);
    });
  });

  group('guards (double taps)', () {
    test('a second submit is a no-op', () {
      final engine = _engine(_config(SessionType.fixedSet));
      final s = _answer(engine, engine.start(), correct: true);
      expect(engine.submit(s, elapsed: _fast), same(s));
      expect(s.answeredCount, 1);
    });

    test('a second advance is a no-op', () {
      final engine = _engine(_config(SessionType.fixedSet));
      final s = engine.advance(_answer(engine, engine.start(), correct: true));
      expect(s.questionNumber, 2);
      expect(engine.advance(s), same(s));
    });

    test('submit with nothing typed is a no-op', () {
      final engine = _engine(_config(SessionType.fixedSet));
      final s = engine.start();
      expect(engine.submit(s, elapsed: _fast), same(s));
    });

    test('end works in every phase, once', () {
      final engine = _engine(_config(SessionType.fixedSet));
      final answering = _typeText(engine, engine.start(), '7');
      final fromAnswering = engine.end(answering);
      expect(fromAnswering.endReason, EndReason.userEnded);
      expect(fromAnswering.entry.text, '7');
      expect(fromAnswering.primaryLabel, 'Submit');

      final feedback = _answer(
        engine,
        engine.advance(_answer(engine, engine.start(), correct: true)),
        correct: false,
      );
      final fromFeedback = engine.end(feedback);
      expect(fromFeedback.endReason, EndReason.userEnded);
      expect(fromFeedback.judgement, feedback.judgement);
      expect(engine.end(fromFeedback), same(fromFeedback));
    });

    test('nothing moves after the session ended', () {
      final engine = _engine(_config(SessionType.open));
      final ended = engine.end(_typeText(engine, engine.start(), '5'));
      expect(engine.press(ended, KeypadKey.digit1), same(ended));
      expect(engine.submit(ended, elapsed: _fast), same(ended));
      expect(engine.advance(ended), same(ended));
    });
  });

  group('level (FR-029–FR-032)', () {
    test('the question on screen keeps its level when levelState changes', () {
      final engine = _engine(
        _config(
          SessionType.open,
          difficulty: const AdaptiveDifficultySetting(DifficultyLevel.l3),
        ),
      );
      var s = engine.start();
      for (var i = 0; i < 2; i++) {
        s = engine.advance(_answer(engine, s, correct: true));
      }
      s = _answer(engine, s, correct: true);
      expect(s.levelState, const LevelState(DifficultyLevel.l4, 0));
      expect(s.question.level, DifficultyLevel.l3, reason: 'FR-032');
      expect(s.judgement!.question.level, DifficultyLevel.l3);

      s = engine.advance(s);
      expect(s.question.level, DifficultyLevel.l4);

      s = _answer(engine, s, correct: false);
      expect(s.levelState.level, DifficultyLevel.l3);
      expect(s.question.level, DifficultyLevel.l4);
      expect(engine.advance(s).question.level, DifficultyLevel.l3);
    });

    test('a slow correct answer does not count toward moving up', () {
      final engine = _engine(
        _config(
          SessionType.open,
          difficulty: const AdaptiveDifficultySetting(DifficultyLevel.l3),
        ),
      );
      var s = engine.start();
      for (final elapsed in [_fast, _fast, const Duration(seconds: 21)]) {
        s = engine.advance(_answer(engine, s, correct: true, elapsed: elapsed));
      }
      expect(s.question.level, DifficultyLevel.l3);
      expect(s.levelState, const LevelState(DifficultyLevel.l3, 0));
    });

    test('a fixed L2 session draws every question at L2', () {
      final engine = _engine(_config(SessionType.fixedSet));
      var s = engine.start();
      for (var i = 0; i < 19; i++) {
        expect(s.question.level, DifficultyLevel.l2);
        s = engine.advance(_answer(engine, s, correct: i % 4 != 0));
        expect(s.levelState, const LevelState(DifficultyLevel.l2, 0));
      }
      expect(s.question.level, DifficultyLevel.l2);
    });
  });
}
