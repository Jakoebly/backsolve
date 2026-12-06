import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/screens/session/question_screen.dart';
import 'package:backsolve/presentation/screens/session/session_end_screen.dart';
import 'package:backsolve/presentation/screens/shell/app_shell.dart';
import 'package:backsolve/presentation/widgets/answer_pill.dart';
import 'package:backsolve/presentation/widgets/answer_row.dart';
import 'package:backsolve/presentation/widgets/session_progress_card.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/question_screen_harness.dart';

/// A fixed set of 20 on Percentages (US1 scenarios 1–8, US2 scenarios 3–5,
/// FR-017–FR-020): the screen driven through its keypad and button, with
/// answers typed from the live question.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => DateTime(2026, 9, 16, 15, 30)).seedIfEmpty();
  });

  tearDown(() => db.close());

  SessionConfig fixedSet({AnswerMode mode = AnswerMode.exact}) => SessionConfig(
    type: SessionType.fixedSet,
    difficulty: const AdaptiveDifficultySetting(DifficultyLevel.l3),
    answerMode: mode,
    categoryIds: const ['percentages'],
    presetKind: PresetKind.category,
  );

  FixedProgress progress(WidgetTester tester) =>
      tester.widget<SessionProgressCard>(find.byType(SessionProgressCard)).data
          as FixedProgress;

  testWidgets('opens above the shell: "Percentages (Fixed)", 1 of 20, 19 left, '
      'an empty row and a disabled Submit (US1 scenario 1)', (tester) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: fixedSet(),
    );
    expect(find.byType(QuestionScreen), findsOneWidget);
    expect(find.byType(AppShell), findsNothing, reason: 'no tab bar');
    expect(find.text('Percentages (Fixed)'), findsOneWidget);
    expect(find.text('1 of 20'), findsOneWidget);
    expect(find.text('19 left'), findsOneWidget);
    expect(progress(tester).answeredCount, 0, reason: 'an empty track');
    expect(find.text('LEVEL 3'), findsOneWidget);
    expect(find.text(h.session.question.text), findsOneWidget);
    expect(h.answerRow, const AnswerRowState.empty());
    expect(find.text('Type your answer here'), findsOneWidget);
    expect(h.primaryButton.label, 'Submit');
    expect(h.primaryButton.onPressed, isNull);
    expect(h.feedback.calls, ['preload'], reason: 'sounds ready up front');
    await h.close();
  });

  testWidgets('typing enables Submit; the bar moves on Submit while the labels '
      'wait for Next question (US1 scenarios 2, 4, 6; FR-020)', (tester) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: fixedSet(),
    );
    final typed = h.rightAnswer;
    await h.type(typed);
    expect(h.answerRow, AnswerRowState.typing(typed));
    expect(h.primaryButton.onPressed, isNotNull);

    await h.tapPrimary();
    expect(
      progress(tester),
      const FixedProgress(questionNumber: 1, answeredCount: 1),
    );
    expect(find.text('1 of 20'), findsOneWidget);
    expect(find.text('19 left'), findsOneWidget);
    expect(h.primaryButton.label, 'Next question');

    final first = h.session.question.text;
    await h.tapPrimary();
    expect(find.text('2 of 20'), findsOneWidget);
    expect(find.text('18 left'), findsOneWidget);
    expect(h.session.question.text, isNot(first));
    expect(h.answerRow, const AnswerRowState.empty(), reason: 'row reset');
    expect(h.primaryButton.label, 'Submit');
    expect(h.primaryButton.onPressed, isNull, reason: 'Submit disabled');
    await h.close();
  });

  testWidgets('a correct answer shows ✓ Correct and the typed value; an '
      'incorrect one shows the struck value, the expected one and '
      '✕ Incorrect (US1 scenarios 4–5, FR-017)', (tester) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: fixedSet(),
    );
    final right = h.rightAnswer;
    await h.answer(correct: true);
    expect(h.answerRow, AnswerRowState.correct(right));
    expect(find.byType(ResultPill), findsOneWidget);
    expect(find.text('Correct'), findsOneWidget);
    expect(find.byType(AnswerModePill), findsNothing, reason: 'replaced');

    await h.tapPrimary();
    final wrong = h.wrongAnswer;
    final expected = h.session.question.displayAnswer;
    await h.answer(correct: false);
    expect(
      h.answerRow,
      AnswerRowState.incorrect(typed: wrong, expected: expected),
    );
    expect(find.text('Incorrect'), findsOneWidget);
    expect(find.byType(AnswerModePill), findsNothing);
    await h.close();
  });

  testWidgets('20 distinct questions; the 20th shows Finish, which leads to '
      '"Session complete."; feedback fires once per Submit (US1 scenarios '
      '6–8, US2 scenario 5)', (tester) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: fixedSet(),
    );
    final texts = <String>{};
    final expectedVerdicts = <String>[];
    for (var n = 1; n <= 20; n++) {
      expect(find.text('$n of 20'), findsOneWidget);
      expect(find.text('${20 - n} left'), findsOneWidget);
      texts.add(h.session.question.text);
      final correct = n % 3 != 0;
      await h.answer(correct: correct);
      expectedVerdicts.add(
        '${correct ? 'correct' : 'incorrect'}(haptics: true)',
      );
      expect(h.feedback.verdicts, expectedVerdicts, reason: 'question $n');
      expect(progress(tester).answeredCount, n);
      expect(h.primaryButton.label, n == 20 ? 'Finish' : 'Next question');
      if (n < 20) await h.tapPrimary();
    }
    expect(texts, hasLength(20), reason: 'no question shown twice');

    await h.tapPrimary();
    expect(find.byType(SessionEndScreen), findsOneWidget);
    expect(find.text('Session complete.'), findsOneWidget);
    expect(find.byType(QuestionScreen), findsNothing);
    expect(h.feedback.verdicts, hasLength(20), reason: 'none after Finish');
    await h.close();
  });

  testWidgets('no haptics while the system asks for reduced motion (FR-018)', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: fixedSet(),
    );
    await h.answer(correct: true);
    await h.tapPrimary();
    await h.answer(correct: false);
    expect(h.feedback.verdicts, [
      'correct(haptics: false)',
      'incorrect(haptics: false)',
    ]);
    await h.close();
  });

  testWidgets('the pill reads "Exact" or "Estimation" to match the session '
      '(US2 scenario 3)', (tester) async {
    for (final (mode, label) in [
      (AnswerMode.exact, 'Exact'),
      (AnswerMode.estimation, 'Estimation'),
    ]) {
      final h = await QuestionScreenHarness.open(
        tester,
        db: db,
        config: fixedSet(mode: mode),
      );
      final pill = find.byType(AnswerModePill);
      expect(tester.widget<AnswerModePill>(pill).label, label);
      expect(find.descendant(of: pill, matching: find.text(label)), findsOne);
      await h.close();
    }
  });

  testWidgets('Estimation: +1.5 % is correct; a wrong answer shows the '
      'expected value at its displayed precision (US2 scenarios 2, 4)', (
    tester,
  ) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: fixedSet(mode: AnswerMode.estimation),
    );
    final near = h.session.question.answer * 1.015;
    // Enough decimals to stay inside ±2 %, never more than six digits.
    final typed = near.toStringAsFixed(
      near >= 1000
          ? 1
          : near >= 100
          ? 2
          : 3,
    );
    await h.type(typed);
    await h.tapPrimary();
    expect(
      h.session.judgement!.correct,
      isTrue,
      reason: '$typed for ${h.session.question}',
    );
    expect(h.answerRow, AnswerRowState.correct(typed));

    await h.tapPrimary();
    final question = h.session.question;
    await h.answer(correct: false);
    expect(
      (h.answerRow as AnswerRowIncorrect).expected,
      question.displayAnswer,
    );
    expect(
      question.displayAnswer,
      matches(question.decimals == 0 ? r'^[\d,]+$' : r'^[\d,]+\.\d$'),
    );
    await h.close();
  });
}
