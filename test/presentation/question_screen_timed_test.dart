import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/screens/session/question_screen.dart';
import 'package:backsolve/presentation/screens/session/session_end_screen.dart';
import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/primary_button.dart';
import 'package:backsolve/presentation/widgets/session_progress_card.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/question_screen_harness.dart';

/// A timed session (US3 scenarios 1–5, FR-021, FR-023, FR-024, SC-005):
/// the injected clock is advanced together with the test's fake time, so
/// the controller's ticker sees exactly the time the test lets pass.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => DateTime(2026, 9, 16, 15, 30)).seedIfEmpty();
  });

  tearDown(() => db.close());

  final timed = SessionConfig(
    type: SessionType.timed,
    difficulty: const AdaptiveDifficultySetting(DifficultyLevel.l2),
    answerMode: AnswerMode.exact,
    categoryIds: const ['growth_cagr'],
    presetKind: PresetKind.category,
  );

  Future<QuestionScreenHarness> open(WidgetTester tester) =>
      QuestionScreenHarness.open(tester, db: db, config: timed);

  TimedProgress progress(WidgetTester tester) =>
      tester.widget<SessionProgressCard>(find.byType(SessionProgressCard)).data
          as TimedProgress;

  /// The colour of the clock label showing [text], and of the bar.
  (Color?, Color) colours(WidgetTester tester, String text) => (
    tester.widget<Text>(find.text(text)).style?.color,
    tester.widget<ProgressBar>(find.byType(ProgressBar)).color,
  );

  bool ended() => find.byType(SessionEndScreen).evaluate().isNotEmpty;

  testWidgets('starts at "0 answered" and 1:00 in teal with a full bar '
      '(US3 scenario 1)', (tester) async {
    final h = await open(tester);
    expect(find.text('Growth & CAGR (Timed)'), findsOneWidget);
    expect(find.text('0 answered'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(
      progress(tester),
      const TimedProgress(answeredCount: 0, remaining: Duration(seconds: 60)),
    );
    expect(colours(tester, '1:00'), (AppColors.primary, AppColors.primary));
    expect(
      tester.widget<ProgressBar>(find.byType(ProgressBar)).fraction,
      1.0,
      reason: 'a full bar',
    );
    await h.close();
  });

  testWidgets('counts down second by second, the bar at the remaining share '
      '(US3 scenario 2, question_timed.png)', (tester) async {
    final h = await open(tester);
    await h.elapse(const Duration(seconds: 1));
    expect(find.text('0:59'), findsOneWidget);
    await h.elapse(const Duration(milliseconds: 400));
    expect(find.text('0:59'), findsOneWidget, reason: 'rounded up');
    await h.elapse(const Duration(milliseconds: 600));
    expect(find.text('0:58'), findsOneWidget);

    await h.elapse(const Duration(milliseconds: 17200));
    expect(find.text('0:41'), findsOneWidget);
    expect(progress(tester).remaining, const Duration(milliseconds: 40800));
    expect(
      tester.widget<ProgressBar>(find.byType(ProgressBar)).fraction,
      closeTo(0.68, 1e-9),
    );
    expect(colours(tester, '0:41'), (AppColors.primary, AppColors.primary));
    await h.close();
  });

  testWidgets('Submit adds one to "answered" and stops the clock until Next '
      'question (US3 scenario 3, FR-023)', (tester) async {
    final h = await open(tester);
    await h.elapse(const Duration(seconds: 5));
    await h.answer(correct: true);
    expect(find.text('1 answered'), findsOneWidget);
    expect(find.text('0:55'), findsOneWidget);

    await h.elapse(const Duration(seconds: 30));
    expect(find.text('0:55'), findsOneWidget, reason: 'frozen in feedback');
    expect(h.remaining, const Duration(seconds: 55));

    await h.tapPrimary();
    expect(find.text('0:55'), findsOneWidget, reason: 'resumes where it was');
    await h.elapse(const Duration(seconds: 2));
    expect(find.text('0:53'), findsOneWidget);

    await h.answer(correct: false);
    expect(find.text('2 answered'), findsOneWidget);
    expect(find.text('0:53'), findsOneWidget);
    await h.close();
  });

  testWidgets('turns red at 0:10 and below (US3 scenario 4, '
      'question_final_seconds.png)', (tester) async {
    final h = await open(tester);
    await h.elapse(const Duration(milliseconds: 49900));
    expect(find.text('0:11'), findsOneWidget);
    expect(colours(tester, '0:11'), (AppColors.primary, AppColors.primary));

    await h.elapse(const Duration(milliseconds: 100));
    expect(find.text('0:10'), findsOneWidget);
    expect(colours(tester, '0:10'), (AppColors.alert, AppColors.alert));

    await h.elapse(const Duration(seconds: 2));
    expect(find.text('0:08'), findsOneWidget);
    expect(colours(tester, '0:08'), (AppColors.alert, AppColors.alert));
    await h.close();
  });

  testWidgets('at 0:00 mid-question the placeholder appears at once; the '
      'typed answer is discarded unjudged (US3 scenario 5, FR-024)', (
    tester,
  ) async {
    final h = await open(tester);
    await h.answer(correct: true);
    await h.tapPrimary();
    await h.type('12');
    await h.elapse(const Duration(seconds: 59));
    expect(find.text('0:01'), findsOneWidget);

    await h.elapse(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(SessionEndScreen), findsOneWidget);
    expect(find.byType(QuestionScreen), findsNothing);
    expect(h.feedback.verdicts, [
      'correct(haptics: true)',
    ], reason: 'no verdict on the discarded answer');
    await h.close();
  });

  testWidgets('a Submit that lands as time runs out loses to the clock', (
    tester,
  ) async {
    final h = await open(tester);
    await h.type(h.rightAnswer);
    // The clock reaches zero, but no tick has seen it yet.
    h.clock.advance(const Duration(seconds: 60));
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(find.byType(SessionEndScreen), findsOneWidget);
    expect(h.feedback.verdicts, isEmpty);
    await h.close();
  });

  testWidgets('the clock stops while the app is in the background (FR-023)', (
    tester,
  ) async {
    final h = await open(tester);
    await h.elapse(const Duration(seconds: 10));
    expect(h.remaining, const Duration(seconds: 50));

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(h.paused, isTrue);
    await h.elapse(const Duration(seconds: 120));
    expect(h.remaining, const Duration(seconds: 50), reason: 'stopped');
    expect(find.byType(QuestionScreen), findsOneWidget, reason: 'not ended');

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(h.paused, isFalse);
    expect(find.text('0:50'), findsOneWidget);
    await h.elapse(const Duration(seconds: 1));
    expect(find.text('0:49'), findsOneWidget);
    await h.close();
  });

  testWidgets('the clock does not move while the end-session sheet is open '
      '(US5 scenario 3, FR-023)', (tester) async {
    final h = await open(tester);
    await h.elapse(const Duration(seconds: 12));
    await h.type('4');
    await h.tapBack();
    expect(find.text('End this session?'), findsOneWidget);

    await h.elapse(const Duration(seconds: 90));
    expect(h.remaining, const Duration(seconds: 48));
    expect(find.byType(QuestionScreen), findsOneWidget, reason: 'not ended');

    await tester.tap(find.text('Keep practicing'));
    await tester.pumpAndSettle();
    expect(find.text('0:48'), findsOneWidget);
    await h.elapse(const Duration(seconds: 3));
    expect(find.text('0:45'), findsOneWidget);
    await h.close();
  });

  testWidgets('SC-005: the session lasts 60 s of answering, ± 1 s, however '
      'long feedback is read', (tester) async {
    final h = await open(tester);
    var answering = Duration.zero;
    var answered = 0;
    while (!ended()) {
      // Seven seconds per question, in 300 ms steps, then a 25 s read of
      // the feedback.
      for (var step = 0; step < 24 && !ended(); step++) {
        const d = Duration(milliseconds: 300);
        await h.elapse(d);
        answering += d;
        await tester.pumpAndSettle();
      }
      if (ended()) break;
      await h.answer(correct: answered.isEven);
      answered++;
      await h.elapse(const Duration(seconds: 25));
      await h.tapPrimary();
    }
    expect(find.byType(SessionEndScreen), findsOneWidget);
    expect(answered, 8);
    expect(
      answering.inMilliseconds,
      inInclusiveRange(59000, 61000),
      reason: 'answering time, while ${answered * 25} s went to feedback',
    );
    await h.close();
  });
}
