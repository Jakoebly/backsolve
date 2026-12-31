import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';

import '../../providers/live_session_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/answer_row.dart';
import '../../widgets/keypad.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/question_card.dart';
import '../../widgets/session_header.dart';
import '../../widgets/session_progress_card.dart';

/// Everything [QuestionView] renders (data-model.md §7). Built from the live
/// session by [QuestionViewData.from], or by hand for golden tests.
final class QuestionViewData {
  const QuestionViewData({
    required this.titleName,
    required this.typeLabel,
    required this.progress,
    required this.levelLabel,
    required this.questionText,
    required this.answerRow,
    required this.unit,
    required this.modeLabel,
    required this.keypadEnabled,
    required this.primaryLabel,
    required this.primaryEnabled,
  });

  /// The view of [view]'s session as it is now.
  ///
  /// The level label is the level of the question on screen, not the level
  /// the next question will be drawn at (FR-032). A timed session's clock
  /// is [LiveSessionView.remaining], which the controller always sets for
  /// timed sessions.
  factory QuestionViewData.from(LiveSessionView view) {
    final s = view.session;
    final judgement = s.judgement;
    final answering = s.phase == SessionPhase.answering;
    return QuestionViewData(
      titleName: sessionTitleName(s.config.categoryIds),
      typeLabel: sessionTypeLabel(s.config.type),
      progress: switch (s.config.type) {
        SessionType.fixedSet => FixedProgress(
          questionNumber: s.questionNumber,
          answeredCount: s.answeredCount,
        ),
        SessionType.timed => TimedProgress(
          answeredCount: s.answeredCount,
          remaining: view.remaining!,
        ),
        SessionType.open => OpenProgress(
          questionNumber: s.questionNumber,
          correctCount: s.correctCount,
          recentOutcomes: s.recentOutcomes,
        ),
      },
      levelLabel: formatLevelLabel(s.question.level),
      questionText: s.question.text,
      answerRow: switch (judgement) {
        null when s.entry.isEmpty => const AnswerRowState.empty(),
        null => AnswerRowState.typing(s.entry.text),
        Judgement(correct: true, :final typed) => AnswerRowState.correct(typed),
        Judgement(:final typed) => AnswerRowState.incorrect(
          typed: typed,
          expected: s.question.displayAnswer,
        ),
      },
      unit: s.question.unit,
      modeLabel: switch (s.config.answerMode) {
        AnswerMode.exact => 'Exact',
        AnswerMode.estimation => 'Estimation',
      },
      keypadEnabled: answering,
      primaryLabel: s.primaryLabel,
      primaryEnabled: answering
          ? s.canSubmit
          : s.phase == SessionPhase.feedback,
    );
  }

  /// The category name or "Mixed Categories" (FR-008).
  final String titleName;

  /// "(Fixed)", "(Timed)" or "(Open)".
  final String typeLabel;

  /// The progress card's variant and values (FR-020–FR-022).
  final ProgressCardData progress;

  /// "LEVEL n" of the question on screen.
  final String levelLabel;

  final String questionText;
  final AnswerRowState answerRow;

  /// The answer-row suffix, or `null` for none.
  final String? unit;

  /// "Exact" or "Estimation".
  final String modeLabel;

  /// False during feedback: the keypad is dimmed and ignores taps.
  final bool keypadEnabled;

  /// "Submit", "Next question" or "Finish".
  final String primaryLabel;

  /// False while nothing is typed (Submit looks disabled).
  final bool primaryEnabled;
}

/// The question screen's layout (FR-007–FR-013, `question_*.png`), from
/// [data] and three callbacks only, with no providers, so golden tests can
/// render any state.
///
/// Top to bottom: header, progress card, question card, answer row, keypad,
/// primary button. The question card has the height of the longest question,
/// whatever it shows, and the keypad takes all spare height, so nothing
/// moves between questions; the page scrolls only
/// when the viewport is shorter than the content's minimum (split screen,
/// large text), the scroll-if-short pattern of Home.
class QuestionView extends StatelessWidget {
  const QuestionView({
    super.key,
    required this.data,
    required this.onBack,
    required this.onKey,
    required this.onPrimary,
    this.primaryCountdown,
  });

  final QuestionViewData data;
  final VoidCallback onBack;
  final ValueChanged<KeypadKey> onKey;
  final VoidCallback onPrimary;

  /// The auto-advance countdown drawn inside the primary button during
  /// feedback (0 → 1), or `null` for no bar.
  final Animation<double>? primaryCountdown;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SessionHeader(
                        name: data.titleName,
                        typeLabel: data.typeLabel,
                        onBack: onBack,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SessionProgressCard(data: data.progress),
                      const SizedBox(height: AppSpacing.sm),
                      QuestionCard(
                        levelLabel: data.levelLabel,
                        text: data.questionText,
                      ),
                      // The row's own height holds the gap to the card.
                      AnswerRow(
                        state: data.answerRow,
                        unit: data.unit,
                        modeLabel: data.modeLabel,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Expanded(
                        child: Keypad(
                          enabled: data.keypadEnabled,
                          onKey: onKey,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      PrimaryButton(
                        label: data.primaryLabel,
                        onPressed: data.primaryEnabled ? onPrimary : null,
                        countdown: primaryCountdown,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
