import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/screens/session/question_screen.dart';
import 'package:backsolve/presentation/screens/session/session_end_screen.dart';
import 'package:backsolve/presentation/widgets/answer_row.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/question_screen_harness.dart';

/// Auto-advance (user requests, 2026-12-01): after Submit, a bar fills
/// "Next question" over 3 s and the next question then appears by itself.
/// A tap still moves on at once; the bar holds wherever the session is
/// paused, and reduced motion does not shorten it.
///
/// Time moves with `tester.pump(d)` (the countdown follows frame time) or
/// `h.elapse(d)` where a timed clock must move too. Submits use
/// `tapPrimary(settle: false)`: settling would run the countdown out.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => DateTime(2026, 9, 16, 15, 30)).seedIfEmpty();
  });

  tearDown(() => db.close());

  SessionConfig config(SessionType type) => SessionConfig(
    type: type,
    difficulty: const AdaptiveDifficultySetting(DifficultyLevel.l3),
    answerMode: AnswerMode.exact,
    categoryIds: const ['percentages'],
    presetKind: PresetKind.category,
  );

  Future<QuestionScreenHarness> open(
    WidgetTester tester, [
    SessionType type = SessionType.fixedSet,
  ]) => QuestionScreenHarness.open(
    tester,
    db: db,
    config: config(type),
    autoAdvance: true,
  );

  /// Types an answer and submits it, leaving the countdown at its start.
  Future<void> submit(QuestionScreenHarness h, {bool correct = true}) async {
    await h.type(correct ? h.rightAnswer : h.wrongAnswer);
    await h.tapPrimary(settle: false);
  }

  for (final type in [SessionType.fixedSet, SessionType.open]) {
    testWidgets('${type.name}: after Submit the bar fills Next question over '
        '3 s, then the next question appears by itself', (tester) async {
      final h = await open(tester, type);
      expect(h.countdown, isNull, reason: 'no bar on Submit');
      await submit(h);
      expect(h.session.phase, SessionPhase.feedback);
      expect(h.primaryButton.label, 'Next question');
      expect(h.countdown, 0);

      await tester.pump(const Duration(milliseconds: 1500));
      expect(h.countdown, closeTo(0.5, 0.001));
      await tester.pump(const Duration(milliseconds: 1400));
      expect(h.countdown, closeTo(2.9 / 3, 0.001));
      expect(h.session.phase, SessionPhase.feedback, reason: 'at 2.9 s');

      // Full at 3 s; an animation completes on the first frame after its
      // duration.
      await tester.pump(const Duration(milliseconds: 100));
      expect(h.countdown, 1);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump();
      expect(h.session.phase, SessionPhase.answering, reason: 'after 3 s');
      expect(h.session.questionNumber, 2);
      expect(h.answerRow, const AnswerRowState.empty());
      expect(h.primaryButton.label, 'Submit');
      expect(h.countdown, isNull);
      expect(h.feedback.verdicts, ['correct(haptics: true)']);
      await h.close();
    });
  }

  testWidgets('a tap on Next question moves on at once; the next feedback '
      'starts its bar from empty', (tester) async {
    final h = await open(tester);
    await submit(h);
    await tester.pump(const Duration(seconds: 2));
    await h.tapPrimary(settle: false);
    expect(h.session.phase, SessionPhase.answering);
    expect(h.session.questionNumber, 2);

    await submit(h, correct: false);
    expect(h.countdown, 0);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(h.countdown, closeTo(0.5, 0.001));
    expect(h.feedback.verdicts, [
      'correct(haptics: true)',
      'incorrect(haptics: true)',
    ]);
    await h.close();
  });

  testWidgets('the bar holds while the end-session sheet is open and goes on '
      'from there after Keep practicing', (tester) async {
    final h = await open(tester);
    await submit(h);
    await tester.pump(const Duration(seconds: 1));
    await h.tapBack();
    expect(find.text('End this session?'), findsOneWidget);
    final held = h.countdown!;
    expect(held, closeTo(1 / 3, 0.001));

    await tester.pump(const Duration(seconds: 30));
    expect(h.countdown, held);
    expect(h.session.phase, SessionPhase.feedback);

    await tester.tap(find.text('Keep practicing'));
    await tester.pump();
    // 2 s were left when the sheet opened.
    await tester.pump(const Duration(milliseconds: 1800));
    expect(h.session.phase, SessionPhase.feedback);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(h.session.phase, SessionPhase.answering);
    expect(h.session.questionNumber, 2);
    await h.close();
  });

  testWidgets('the bar holds while the app is in the background', (
    tester,
  ) async {
    final h = await open(tester);
    await submit(h);
    await tester.pump(const Duration(seconds: 1));

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(h.paused, isTrue);
    await tester.pump(const Duration(minutes: 2));
    expect(h.session.phase, SessionPhase.feedback);
    expect(h.countdown, closeTo(1 / 3, 0.001));

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1800));
    expect(h.session.phase, SessionPhase.feedback, reason: '2 s were left');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(h.session.phase, SessionPhase.answering);
    await h.close();
  });

  testWidgets('a fixed set runs through on its own: after the 20th answer '
      'Finish runs out too and shows "Session complete."', (tester) async {
    final h = await open(tester);
    for (var n = 1; n <= 20; n++) {
      expect(find.text('$n of 20'), findsOneWidget);
      // Settling runs the countdown out.
      await h.answer(correct: n.isEven);
    }
    expect(find.byType(SessionEndScreen), findsOneWidget);
    expect(find.byType(QuestionScreen), findsNothing);
    expect(h.feedback.verdicts, hasLength(20));
    await h.close();
  });

  testWidgets('timed: the clock stays stopped through the countdown and runs '
      'again on the next question (FR-023)', (tester) async {
    final h = await open(tester, SessionType.timed);
    await h.elapse(const Duration(seconds: 10));
    await submit(h);
    expect(h.remaining, const Duration(seconds: 50));

    await h.elapse(const Duration(milliseconds: 2900));
    expect(h.session.phase, SessionPhase.feedback);
    expect(h.remaining, const Duration(seconds: 50));
    await h.elapse(const Duration(milliseconds: 200));
    await tester.pump();
    expect(h.session.phase, SessionPhase.answering);
    expect(find.text('0:50'), findsOneWidget);

    await h.elapse(const Duration(seconds: 1));
    expect(find.text('0:49'), findsOneWidget);
    await h.close();
  });

  testWidgets('reduced motion keeps the full 3 s (the system would otherwise '
      'run animations at 5 % of their length)', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = await open(tester);
    await submit(h);
    await tester.pump(const Duration(milliseconds: 2900));
    expect(h.session.phase, SessionPhase.feedback);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(h.session.phase, SessionPhase.answering);
    await h.close();
  });
}
