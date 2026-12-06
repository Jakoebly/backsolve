import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/widgets/question_card.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/question_screen_harness.dart';

/// Adaptive difficulty through the screen (US6 scenarios 1–7, FR-029–FR-032):
/// the "LEVEL n" label of every next question follows the rule, with the
/// fake answering clock making each answer fast or slow against the level's
/// time target (L3: 20 s).
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => DateTime(2026, 9, 16, 15, 30)).seedIfEmpty();
  });

  tearDown(() => db.close());

  SessionConfig config(DifficultySetting difficulty) => SessionConfig(
    type: SessionType.fixedSet,
    difficulty: difficulty,
    answerMode: AnswerMode.exact,
    categoryIds: const ['percentages'],
    presetKind: PresetKind.category,
  );

  const fast = Duration(seconds: 5);
  const slow = Duration(seconds: 21);

  /// The label on screen, checked against the level the question was drawn
  /// at (FR-032: the label is the question's own level).
  String level(WidgetTester tester, QuestionScreenHarness h) {
    final label = tester
        .widget<QuestionCard>(find.byType(QuestionCard))
        .levelLabel;
    expect(label, 'LEVEL ${h.session.question.level.number}');
    return label;
  }

  /// Takes [time] on the current question, answers it, and stays on the
  /// feedback.
  Future<void> answerIn(
    QuestionScreenHarness h,
    Duration time, {
    bool correct = true,
  }) async {
    await h.elapse(time);
    await h.answer(correct: correct);
  }

  /// [answerIn], then Next question.
  Future<void> step(
    QuestionScreenHarness h,
    Duration time, {
    bool correct = true,
  }) async {
    await answerIn(h, time, correct: correct);
    await h.tapPrimary();
  }

  testWidgets('an adaptive L4 start shows "LEVEL 4" on the first question '
      '(scenario 1)', (tester) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: config(const AdaptiveDifficultySetting(DifficultyLevel.l4)),
    );
    expect(level(tester, h), 'LEVEL 4');
    await h.close();
  });

  testWidgets('from L3, three fast correct answers move the next question to '
      'L4, while the third answer\'s feedback still shows LEVEL 3 '
      '(scenarios 2, 7)', (tester) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: config(const AdaptiveDifficultySetting(DifficultyLevel.l3)),
    );
    await step(h, fast);
    expect(level(tester, h), 'LEVEL 3');
    await step(h, fast);
    expect(level(tester, h), 'LEVEL 3');

    // Exactly the target counts as fast (inclusive, R-03).
    await answerIn(h, const Duration(seconds: 20));
    expect(h.session.phase, SessionPhase.feedback);
    expect(level(tester, h), 'LEVEL 3', reason: 'feedback keeps its level');

    await h.tapPrimary();
    expect(level(tester, h), 'LEVEL 4');
    await h.close();
  });

  testWidgets('a slow correct answer keeps L3 and restarts the streak '
      '(scenario 3)', (tester) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: config(const AdaptiveDifficultySetting(DifficultyLevel.l3)),
    );
    await step(h, fast);
    await step(h, fast);
    await step(h, slow);
    expect(level(tester, h), 'LEVEL 3');

    // Two more fast answers are not enough: the run starts again.
    await step(h, fast);
    await step(h, fast);
    expect(level(tester, h), 'LEVEL 3');
    await step(h, fast);
    expect(level(tester, h), 'LEVEL 4');
    await h.close();
  });

  testWidgets('a wrong answer moves the next question down to L2 and '
      'restarts the streak (scenario 4)', (tester) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: config(const AdaptiveDifficultySetting(DifficultyLevel.l3)),
    );
    await step(h, fast);
    await step(h, fast);
    await answerIn(h, fast, correct: false);
    expect(level(tester, h), 'LEVEL 3', reason: 'feedback keeps its level');
    await h.tapPrimary();
    expect(level(tester, h), 'LEVEL 2');

    // The streak restarted: two fast answers at L2 do not move it.
    await step(h, fast);
    await step(h, fast);
    expect(level(tester, h), 'LEVEL 2');
    await h.close();
  });

  testWidgets('the level is clamped: L5 stays at L5 after three fast correct '
      'answers, L1 stays at L1 after a wrong one (scenario 5)', (tester) async {
    final top = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: config(const AdaptiveDifficultySetting(DifficultyLevel.l5)),
    );
    for (var i = 0; i < 3; i++) {
      await step(top, fast);
    }
    expect(level(tester, top), 'LEVEL 5');
    await top.close();

    final bottom = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: config(const AdaptiveDifficultySetting(DifficultyLevel.l1)),
    );
    await step(bottom, fast, correct: false);
    expect(level(tester, bottom), 'LEVEL 1');
    await bottom.close();
  });

  testWidgets('time with the end-session sheet open does not count toward '
      'the target (FR-023)', (tester) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: config(const AdaptiveDifficultySetting(DifficultyLevel.l3)),
    );
    await step(h, fast);
    await step(h, fast);

    // 30 s under the sheet plus 5 s answering: 5 s on the stopwatch.
    await h.elapse(const Duration(seconds: 3));
    await h.tapBack();
    expect(find.text('End this session?'), findsOneWidget);
    await h.elapse(const Duration(seconds: 30));
    await tester.tap(find.text('Keep practicing'));
    await tester.pumpAndSettle();
    await answerIn(h, const Duration(seconds: 2));
    await h.tapPrimary();
    expect(level(tester, h), 'LEVEL 4', reason: 'the third answer was fast');
    await h.close();
  });

  testWidgets('a fixed L2 session stays at LEVEL 2 through fast, slow and '
      'wrong answers (scenario 6)', (tester) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: config(const FixedDifficultySetting(DifficultyLevel.l2)),
    );
    expect(level(tester, h), 'LEVEL 2');
    final script = [
      (fast, true),
      (fast, true),
      (fast, true),
      (fast, true),
      (slow, true),
      (fast, false),
      (fast, false),
      (fast, true),
    ];
    for (final (time, correct) in script) {
      await step(h, time, correct: correct);
      expect(level(tester, h), 'LEVEL 2');
    }
    await h.close();
  });
}
