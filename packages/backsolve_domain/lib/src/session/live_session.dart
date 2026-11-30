import '../difficulty/level_rule.dart';
import '../models/session_config.dart';
import '../models/session_type.dart';
import '../questions/answer_entry.dart';
import '../questions/judging.dart';
import '../questions/question.dart';

/// Where a session is: the user is typing, feedback is shown, or it is over.
enum SessionPhase { answering, feedback, ended }

/// Why a session ended (FR-035).
enum EndReason {
  /// "Finish" after the 20th fixed-set question.
  finished,

  /// The timed clock reached 0:00.
  timeUp,

  /// "End session" in the end-session sheet.
  userEnded,
}

/// An immutable snapshot of a running session (data-model.md §5). Only
/// `SessionEngine` produces new snapshots.
final class LiveSession {
  LiveSession({
    required this.config,
    required List<String> contentCategoryIds,
    required this.phase,
    required this.endReason,
    required this.question,
    required this.questionNumber,
    required this.entry,
    required this.judgement,
    required this.answeredCount,
    required this.correctCount,
    required List<bool> recentOutcomes,
    required this.levelState,
    required this.answeringTimeUsed,
  }) : assert(questionNumber >= 1, 'questionNumber starts at 1'),
       assert(
         (phase == SessionPhase.ended) == (endReason != null),
         'endReason is set exactly when the session has ended',
       ),
       assert(
         recentOutcomes.length <= recentOutcomeWindow,
         'the strip holds at most $recentOutcomeWindow outcomes',
       ),
       contentCategoryIds = List.unmodifiable(contentCategoryIds),
       recentOutcomes = List.unmodifiable(recentOutcomes);

  /// The open-mode strip shows this many of the latest outcomes (FR-022).
  static const int recentOutcomeWindow = 10;

  /// The configuration as started; the title follows it (FR-008).
  final SessionConfig config;

  /// The configured categories with content, which questions are drawn
  /// from (FR-003).
  final List<String> contentCategoryIds;

  final SessionPhase phase;

  /// Set only when [phase] is [SessionPhase.ended].
  final EndReason? endReason;

  /// The question on screen.
  final Question question;

  /// The "n" of "n of 20" and "Question n", from 1. It changes only when
  /// the next question appears (FR-020, FR-022).
  final int questionNumber;

  /// The typed answer; frozen during feedback.
  final AnswerEntry entry;

  /// The verdict on the question on screen: set on Submit, cleared when the
  /// next question appears. A session that ends from feedback keeps it, so
  /// its last frame still shows that feedback.
  final Judgement? judgement;

  /// Answers submitted so far: the fixed bar and "k answered" (FR-020,
  /// FR-021).
  final int answeredCount;

  /// Correct answers so far: "c correct" (FR-022).
  final int correctCount;

  /// The open strip: the latest outcomes (true = correct), oldest first, at
  /// most [recentOutcomeWindow] (FR-022).
  final List<bool> recentOutcomes;

  /// The level the **next** question is drawn at. The question on screen
  /// keeps its own `question.level` (FR-032).
  final LevelState levelState;

  /// The answering time of every submitted question, summed: what the timed
  /// clock has used (research R-07).
  final Duration answeringTimeUsed;

  bool get isTimed => config.type == SessionType.timed;
  bool get isFixedSet => config.type == SessionType.fixedSet;
  bool get isOpen => config.type == SessionType.open;

  /// The share of the fixed set already answered, 0–1 (FR-020).
  double get fixedProgress =>
      answeredCount / SessionType.fixedSet.questionCount!;

  /// Whether the last fixed-set question has been answered, so the button
  /// reads "Finish" (FR-019).
  bool get isLastFixedQuestion =>
      isFixedSet && answeredCount == SessionType.fixedSet.questionCount;

  /// The primary button: "Submit" while answering, then "Next question", or
  /// "Finish" after the 20th fixed-set answer (FR-013, FR-019).
  String get primaryLabel {
    if (judgement == null) return 'Submit';
    return isLastFixedQuestion ? 'Finish' : 'Next question';
  }

  /// Whether Submit is enabled: answering with at least one digit typed.
  bool get canSubmit => phase == SessionPhase.answering && entry.canSubmit;

  /// A copy with the given fields replaced. The nullable [endReason] and
  /// [judgement] are getters, so `judgement: () => null` clears it; omit
  /// them to keep the current value.
  LiveSession copyWith({
    SessionPhase? phase,
    EndReason? Function()? endReason,
    Question? question,
    int? questionNumber,
    AnswerEntry? entry,
    Judgement? Function()? judgement,
    int? answeredCount,
    int? correctCount,
    List<bool>? recentOutcomes,
    LevelState? levelState,
    Duration? answeringTimeUsed,
  }) {
    return LiveSession(
      config: config,
      contentCategoryIds: contentCategoryIds,
      phase: phase ?? this.phase,
      endReason: endReason == null ? this.endReason : endReason(),
      question: question ?? this.question,
      questionNumber: questionNumber ?? this.questionNumber,
      entry: entry ?? this.entry,
      judgement: judgement == null ? this.judgement : judgement(),
      answeredCount: answeredCount ?? this.answeredCount,
      correctCount: correctCount ?? this.correctCount,
      recentOutcomes: recentOutcomes ?? this.recentOutcomes,
      levelState: levelState ?? this.levelState,
      answeringTimeUsed: answeringTimeUsed ?? this.answeringTimeUsed,
    );
  }

  @override
  String toString() =>
      'LiveSession(${config.type.name}, ${phase.name}'
      '${endReason == null ? '' : ' ${endReason!.name}'}, '
      'Q$questionNumber "${question.text}", entry "${entry.text}", '
      'answered $answeredCount, correct $correctCount, $levelState)';
}
