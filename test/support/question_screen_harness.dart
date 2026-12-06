import 'dart:math';

import 'package:backsolve/app.dart';
import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/presentation/navigation/app_router.dart';
import 'package:backsolve/presentation/navigation/app_routes.dart';
import 'package:backsolve/presentation/navigation/session_route_params.dart';
import 'package:backsolve/presentation/providers/database_providers.dart';
import 'package:backsolve/presentation/providers/live_session_controller.dart';
import 'package:backsolve/presentation/providers/session_runtime_providers.dart';
import 'package:backsolve/presentation/screens/session/question_view.dart';
import 'package:backsolve/presentation/widgets/answer_row.dart';
import 'package:backsolve/presentation/widgets/keypad.dart';
import 'package:backsolve/presentation/widgets/primary_button.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_monotonic_clock.dart';
import 'recording_answer_feedback.dart';

/// The question screen opened the way the app opens it: the real app on an
/// in-memory database, then `pushNamed(session)` with [config] encoded
/// (feature 003 contracts/presentation.md §7).
///
/// Randomness is seeded, time comes from [clock], and sound and haptics go
/// to [feedback], so no test touches the audio plugin. End every test with
/// [close]: it returns the shared router to Home and disposes the tree so
/// drift's cleanup timer fires inside the test.
///
/// Auto-advance is off unless a test opens with `autoAdvance: true`:
/// settling the screen would otherwise run the feedback countdown out and
/// move on by itself.
class QuestionScreenHarness {
  QuestionScreenHarness._(this.tester, this.config);

  final WidgetTester tester;
  final SessionConfig config;

  /// Every `preload` / `correct` / `incorrect` call, in order.
  final RecordingAnswerFeedback feedback = RecordingAnswerFeedback();

  /// The monotonic clock the session measures answering time with.
  final FakeMonotonicClock clock = FakeMonotonicClock();

  /// Pumps the app on [db] at [size] (1 px per dp) and opens [config].
  /// With [autoAdvance], feedback moves on after the app's real delay.
  static Future<QuestionScreenHarness> open(
    WidgetTester tester, {
    required AppDatabase db,
    required SessionConfig config,
    int seed = 42,
    Size size = const Size(360, 800),
    bool autoAdvance = false,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final harness = QuestionScreenHarness._(tester, config);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => DateTime(2026, 9, 16, 15, 30)),
          randomProvider.overrideWithValue(Random(seed)),
          monotonicClockProvider.overrideWithValue(harness.clock.now),
          answerFeedbackProvider.overrideWithValue(harness.feedback),
          if (!autoAdvance) autoAdvanceDelayProvider.overrideWithValue(null),
        ],
        child: const BacksolveApp(),
      ),
    );
    await tester.pumpAndSettle();
    appRouter.pushNamed(
      AppRoutes.session,
      queryParameters: SessionRouteParams.encode(config),
    );
    await tester.pumpAndSettle();
    return harness;
  }

  /// The live session behind the screen.
  LiveSession get session => _view.session;

  /// The timed clock as the controller last published it; `null` for fixed
  /// and open sessions.
  Duration? get remaining => _view.remaining;

  /// Whether anything (the sheet, the background) pauses the session.
  bool get paused => _view.paused;

  LiveSessionView get _view {
    final element = tester.element(find.byType(BacksolveApp));
    return ProviderScope.containerOf(
      element,
    ).read(liveSessionControllerProvider(config));
  }

  /// The answer row's current state.
  AnswerRowState get answerRow =>
      tester.widget<AnswerRow>(find.byType(AnswerRow)).state;

  /// The question screen's primary button (not the end-session sheet's).
  Finder get _primary => find.descendant(
    of: find.byType(QuestionView),
    matching: find.byType(PrimaryButton),
  );

  /// The primary button's label and whether it is enabled.
  PrimaryButton get primaryButton => tester.widget<PrimaryButton>(_primary);

  /// The elapsed share of the auto-advance countdown in the primary button,
  /// or `null` while it shows none.
  double? get countdown => primaryButton.countdown?.value;

  /// Taps the keypad key labelled [c]: a digit, `.`, or `<` for backspace.
  Future<void> tapKey(String c) async {
    final key = c == '<'
        ? find.bySemanticsLabel('Backspace')
        : find.descendant(of: find.byType(Keypad), matching: find.text(c));
    await _tapVisible(key);
    await tester.pump();
  }

  /// Lets [d] pass on the session's clock and in the test's fake time
  /// together, so a timed session's ticker sees it and the screen shows it.
  Future<void> elapse(Duration d) async {
    clock.advance(d);
    await tester.pump(d);
  }

  /// Taps the header's back chevron and lets the result settle.
  Future<void> tapBack() async {
    await _tapVisible(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
  }

  /// Sends the system back (gesture or button) and lets it settle.
  Future<void> systemBack() async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Scrolls [finder] into view, then taps it. The page scrolls when the
  /// question is long, which the test font (1 em per glyph) makes likely.
  Future<void> _tapVisible(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
  }

  /// Types [text] key by key (see [tapKey]).
  Future<void> type(String text) async {
    for (final c in text.split('')) {
      await tapKey(c);
    }
  }

  /// Taps the primary button (Submit, Next question or Finish) once, then
  /// lets the result settle, or with `settle: false` pumps one frame only
  /// (a running countdown never settles before it runs out).
  Future<void> tapPrimary({bool settle = true}) async {
    await _tapVisible(_primary);
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  /// The answer on screen as it would be typed: the shown answer, no commas.
  String get rightAnswer => session.question.displayAnswer.replaceAll(',', '');

  /// A value far from the answer on screen, wrong in both modes.
  String get wrongAnswer => session.question.answer < 1000 ? '99999' : '1';

  /// Types the right or a wrong answer and submits it.
  Future<void> answer({required bool correct}) async {
    await type(correct ? rightAnswer : wrongAnswer);
    await tapPrimary();
  }

  /// Returns the shared router to Home and disposes the tree.
  Future<void> close() async {
    appRouter.go(AppRoutes.homePath);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    // A duration is needed: a plain pump() only flushes microtasks and
    // would leave drift's zero-duration cleanup timers queued.
    await tester.pump(const Duration(milliseconds: 1));
  }
}
