import 'dart:async';

import 'package:backsolve/presentation/screens/session/question_view.dart';
import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/answer_row.dart';
import 'package:backsolve/presentation/widgets/end_session_sheet.dart';
import 'package:backsolve/presentation/widgets/primary_button.dart';
import 'package:backsolve/presentation/widgets/session_progress_card.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/gestures.dart' show kPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/real_fonts.dart';

/// One golden per mockup in `docs/mockups_screens/question_*.png`
/// (feature 003 contracts/presentation.md §6, research R-10).
///
/// Each renders the pure [QuestionView] from a hand-built state, so the
/// images never depend on question generation. The frame is the mockups'
/// own: 360 × 800 dp at 1.2 px per dp (432 × 960 px), with the status bar
/// (36 dp) and gesture bar (21 dp) as view padding, so a golden overlays
/// its mockup directly. Real Roboto and Material icons are loaded; without
/// them the goldens are skipped rather than compared in the test font.
///
/// Regenerate with `flutter test --update-goldens test/presentation/goldens`
/// and review every image beside its mockup before committing (SC-006).
/// The deliberate differences: the title follows FR-008 ("Growth & CAGR"
/// for the mockups' illustrative "Percentages & Growth"), the open strip
/// always has ten slices and its question number follows FR-022, and Roboto
/// stands in for the mockups' canvas font.
///
/// Changes since the mockups, on the user's request (2026-12-01): titles one
/// step larger (20), the question text in Medium, and the auto-advance bar
/// in "Next question", drawn at 75 % as in the user's countdown mockups.
/// Since 2026-12-30 the question text is 22, so that the longest question
/// fits a Galaxy S23; question_long shows that one and has no mockup.
/// Since 2026-12-31 the question card always has that question's height, so
/// the keys are shorter than in the mockups and a shorter question is centred
/// vertically in the card.
void main() {
  late bool fontsLoaded;

  setUpAll(() async {
    fontsLoaded = await loadRealFonts();
  });

  /// The mockups' shared state: "7 of 20" with 6 answered, typing "33.3"
  /// in an Estimation session, Submit enabled.
  QuestionViewData base({
    String typeLabel = '(Fixed)',
    AnswerRowState answerRow = const AnswerRowState.typing('33.3'),
    ProgressCardData progress = const FixedProgress(
      questionNumber: 7,
      answeredCount: 6,
    ),
    String modeLabel = 'Estimation',
    bool keypadEnabled = true,
    String primaryLabel = 'Submit',
    bool primaryEnabled = true,
    String questionText =
        r'Revenue grew from $4.2M to $5.6M. What is the growth rate?',
    String unit = '%',
  }) => QuestionViewData(
    titleName: 'Growth & CAGR',
    typeLabel: typeLabel,
    progress: progress,
    levelLabel: 'LEVEL 4',
    questionText: questionText,
    answerRow: answerRow,
    unit: unit,
    modeLabel: modeLabel,
    keypadEnabled: keypadEnabled,
    primaryLabel: primaryLabel,
    primaryEnabled: primaryEnabled,
  );

  /// Feedback after the 7th answer: the bar at 7/20, the keypad dimmed.
  QuestionViewData feedback(AnswerRowState answerRow) => base(
    answerRow: answerRow,
    progress: const FixedProgress(questionNumber: 7, answeredCount: 7),
    keypadEnabled: false,
    primaryLabel: 'Next question',
  );

  /// Pumps [data] in the mockup frame, with [countdown] in the primary
  /// button. Returns `false` (and marks the test skipped) when the real
  /// fonts are missing.
  Future<bool> pumpQuestionView(
    WidgetTester tester,
    QuestionViewData data, {
    double? countdown,
  }) async {
    if (!fontsLoaded) {
      markTestSkipped('Roboto not found in the Flutter SDK cache');
      return false;
    }
    const pxPerDp = 1.2;
    const insets = FakeViewPadding(top: 36 * pxPerDp, bottom: 21 * pxPerDp);
    tester.view
      ..physicalSize = const Size(360 * pxPerDp, 800 * pxPerDp)
      ..devicePixelRatio = pxPerDp
      ..padding = insets
      ..viewPadding = insets;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        debugShowCheckedModeBanner: false,
        home: QuestionView(
          data: data,
          onBack: () {},
          onKey: (_) {},
          onPrimary: () {},
          primaryCountdown: countdown == null
              ? null
              : AlwaysStoppedAnimation(countdown),
        ),
      ),
    );
    return true;
  }

  /// Compares the whole screen. The root [View] is captured in physical
  /// pixels (432 × 960); any widget below it would be captured at 1 px per
  /// dp, and would miss overlays such as a modal sheet.
  Future<void> expectGolden(String name) =>
      expectLater(find.byType(View), matchesGoldenFile('$name.png'));

  testWidgets('question_fixed: typing 33.3, Estimation, 7 of 20', (
    tester,
  ) async {
    if (!await pumpQuestionView(tester, base())) return;
    await expectGolden('question_fixed');
  });

  testWidgets('question_empty: placeholder, caret, Submit disabled', (
    tester,
  ) async {
    final data = base(
      answerRow: const AnswerRowState.empty(),
      primaryEnabled: false,
    );
    if (!await pumpQuestionView(tester, data)) return;
    await expectGolden('question_empty');
  });

  testWidgets('question_submit_pressed: Submit held down', (tester) async {
    if (!await pumpQuestionView(tester, base())) return;
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PrimaryButton)),
    );
    // Inside a scroll view the tap-down waits out the press timeout.
    await tester.pump(kPressTimeout + const Duration(milliseconds: 50));
    await expectGolden('question_submit_pressed');
    await gesture.up();
    await tester.pump();
  });

  testWidgets('question_correct: ✓ Correct, ink underline, Next question '
      'three quarters through its countdown', (tester) async {
    final data = feedback(const AnswerRowState.correct('33.3'));
    if (!await pumpQuestionView(tester, data, countdown: 0.75)) return;
    await expectGolden('question_correct');
  });

  testWidgets('question_incorrect: struck 25.0 %, then 33.3 %, ✕ Incorrect, '
      'the countdown at three quarters', (tester) async {
    final data = feedback(
      const AnswerRowState.incorrect(typed: '25.0', expected: '33.3'),
    );
    if (!await pumpQuestionView(tester, data, countdown: 0.75)) return;
    await expectGolden('question_incorrect');
  });

  testWidgets('question_exact: the fixed state with the Exact pill', (
    tester,
  ) async {
    if (!await pumpQuestionView(tester, base(modeLabel: 'Exact'))) return;
    await expectGolden('question_exact');
  });

  testWidgets('question_timed: 6 answered, 0:41, the bar at 41/60', (
    tester,
  ) async {
    final data = base(
      typeLabel: '(Timed)',
      progress: const TimedProgress(
        answeredCount: 6,
        remaining: Duration(seconds: 41),
      ),
    );
    if (!await pumpQuestionView(tester, data)) return;
    await expectGolden('question_timed');
  });

  testWidgets('question_final_seconds: 0:08 and the bar in alert red', (
    tester,
  ) async {
    final data = base(
      typeLabel: '(Timed)',
      progress: const TimedProgress(
        answeredCount: 6,
        remaining: Duration(seconds: 8),
      ),
    );
    if (!await pumpQuestionView(tester, data)) return;
    await expectGolden('question_final_seconds');
  });

  testWidgets('question_open: Question 8, 6 correct, T T T R T T T + 3 empty', (
    tester,
  ) async {
    // The mockup reads "Question 7" beside seven answered slices, which
    // FR-022 rules out (question n on screen means n − 1 answered): the
    // strip and "6 correct" are kept, the number follows the rule (R-10).
    final data = base(
      typeLabel: '(Open)',
      progress: const OpenProgress(
        questionNumber: 8,
        correctCount: 6,
        recentOutcomes: [true, true, true, false, true, true, true],
      ),
    );
    if (!await pumpQuestionView(tester, data)) return;
    await expectGolden('question_open');
  });

  testWidgets('question_long: the longest question', (tester) async {
    final data = base(
      questionText:
          r'Price is $50 and variable cost is $30 per unit. Fixed costs are '
          r'$180K. How many units are needed for a profit margin of 20%?',
      answerRow: const AnswerRowState.typing('18000'),
      unit: 'units',
    );
    if (!await pumpQuestionView(tester, data)) return;
    await expectGolden('question_long');
  });

  testWidgets('question_end_session: the real sheet over the fixed state', (
    tester,
  ) async {
    if (!await pumpQuestionView(tester, base())) return;
    unawaited(
      showEndSessionSheet(
        tester.element(find.byType(QuestionView)),
        type: SessionType.fixedSet,
      ),
    );
    await tester.pumpAndSettle();
    await expectGolden('question_end_session');
  });
}
