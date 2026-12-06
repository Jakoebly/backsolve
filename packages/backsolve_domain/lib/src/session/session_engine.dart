import '../difficulty/level_rule.dart';
import '../models/session_config.dart';
import '../models/session_type.dart';
import '../questions/answer_entry.dart';
import '../questions/judging.dart';
import '../questions/question_generator.dart';
import 'live_session.dart';

/// The pure transitions of a running session (data-model.md §5).
///
/// Every method takes a [LiveSession] and returns the next one. A call in a
/// phase where it does not apply returns its input unchanged (the same
/// instance), so a double tap on Submit or Next question can neither judge
/// twice nor skip a question.
///
/// ```text
///             press (typing)
///             ┌────┐
///             ▼    │
///  start ─▶ ANSWERING ──submit──▶ FEEDBACK
///             ▲                    │
///             └──────advance───────┘ (not the 20th fixed question)
///  ANSWERING ──expire (timed, 0:00)──▶ ENDED(timeUp)
///  FEEDBACK  ──advance (20th fixed)──▶ ENDED(finished)
///  any       ──end (sheet)──────────▶ ENDED(userEnded)
/// ```
///
/// Time is an input: the caller measures each question's answering time
/// (research R-07) and passes it to [submit] and [remaining].
final class SessionEngine {
  SessionEngine({required this.config, required QuestionGenerator generator})
    : _generator = generator,
      _levelRule = LevelRule.from(config.difficulty);

  final SessionConfig config;
  final QuestionGenerator _generator;
  final LevelRule _levelRule;

  /// The timed session's length (FR-021).
  static final Duration timedDuration = Duration(
    seconds: SessionType.timed.durationSeconds!,
  );

  /// The first question, drawn at the rule's start level, ready to answer.
  LiveSession start() {
    final levelState = _levelRule.start;
    return LiveSession(
      config: config,
      contentCategoryIds: _generator.categoryIds,
      phase: SessionPhase.answering,
      endReason: null,
      question: _generator.next(levelState.level),
      questionNumber: 1,
      entry: const AnswerEntry.empty(),
      judgement: null,
      answeredCount: 0,
      correctCount: 0,
      recentOutcomes: const [],
      levelState: levelState,
      answeringTimeUsed: Duration.zero,
    );
  }

  /// Types [key] while answering (FR-014).
  LiveSession press(LiveSession s, KeypadKey key) {
    if (s.phase != SessionPhase.answering) return s;
    final entry = s.entry.press(key);
    return identical(entry, s.entry) ? s : s.copyWith(entry: entry);
  }

  /// Judges the typed answer once and shows feedback (FR-017). [elapsed] is
  /// the question's answering time.
  ///
  /// A timed session whose clock is used up by [elapsed] expires instead:
  /// when time runs out "at the same moment" as Submit, the clock wins.
  LiveSession submit(LiveSession s, {required Duration elapsed}) {
    if (!s.canSubmit) return s;
    if (s.isTimed && remaining(s, currentElapsed: elapsed) <= Duration.zero) {
      return expire(s);
    }
    final correct = judge(s.question, s.entry.text, config.answerMode);
    final outcomes = [...s.recentOutcomes, correct];
    return s.copyWith(
      phase: SessionPhase.feedback,
      judgement: () => Judgement(
        question: s.question,
        typed: s.entry.text,
        correct: correct,
        elapsed: elapsed,
      ),
      answeredCount: s.answeredCount + 1,
      correctCount: s.correctCount + (correct ? 1 : 0),
      recentOutcomes: outcomes.length > LiveSession.recentOutcomeWindow
          ? outcomes.sublist(outcomes.length - LiveSession.recentOutcomeWindow)
          : outcomes,
      levelState: _levelRule.next(
        s.levelState,
        correct: correct,
        elapsed: elapsed,
      ),
      answeringTimeUsed: s.answeringTimeUsed + elapsed,
    );
  }

  /// Leaves feedback (FR-019): the next question with an empty answer, or,
  /// after the 20th fixed-set answer, the end of the session.
  LiveSession advance(LiveSession s) {
    if (s.phase != SessionPhase.feedback) return s;
    if (s.isLastFixedQuestion) {
      return s.copyWith(
        phase: SessionPhase.ended,
        endReason: () => EndReason.finished,
      );
    }
    return s.copyWith(
      phase: SessionPhase.answering,
      question: _generator.next(s.levelState.level),
      questionNumber: s.questionNumber + 1,
      entry: const AnswerEntry.empty(),
      judgement: () => null,
    );
  }

  /// Ends a timed session whose clock reached zero while answering; the
  /// typed answer is discarded and not judged (FR-024).
  LiveSession expire(LiveSession s) {
    if (s.phase != SessionPhase.answering || !s.isTimed) return s;
    return s.copyWith(
      phase: SessionPhase.ended,
      endReason: () => EndReason.timeUp,
      entry: const AnswerEntry.empty(),
    );
  }

  /// Ends the session from the end-session sheet, in any phase (FR-034).
  LiveSession end(LiveSession s) {
    if (s.phase == SessionPhase.ended) return s;
    return s.copyWith(
      phase: SessionPhase.ended,
      endReason: () => EndReason.userEnded,
    );
  }

  /// The timed clock: 60 s minus the answering time of the submitted
  /// questions and [currentElapsed], the running question's time so far,
  /// never below zero (research R-07). [currentElapsed] only counts while
  /// answering: during feedback the question's time is already in
  /// `answeringTimeUsed`. A session that ran out of time reads zero.
  ///
  /// Throws a [StateError] for a session that is not timed.
  Duration remaining(LiveSession s, {required Duration currentElapsed}) {
    if (!s.isTimed) {
      throw StateError('only a timed session has a clock');
    }
    if (s.endReason == EndReason.timeUp) return Duration.zero;
    final current = s.phase == SessionPhase.answering
        ? currentElapsed
        : Duration.zero;
    final left = timedDuration - s.answeringTimeUsed - current;
    return left.isNegative ? Duration.zero : left;
  }
}
