import 'dart:math';

import 'package:backsolve/app.dart';
import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/repositories/session_repository.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/navigation/app_router.dart';
import 'package:backsolve/presentation/navigation/app_routes.dart';
import 'package:backsolve/presentation/navigation/session_route_params.dart';
import 'package:backsolve/presentation/providers/database_providers.dart';
import 'package:backsolve/presentation/providers/live_session_controller.dart';
import 'package:backsolve/presentation/providers/session_runtime_providers.dart';
import 'package:backsolve/presentation/screens/home/home_screen.dart';
import 'package:backsolve/presentation/screens/practice/practice_screen.dart';
import 'package:backsolve/presentation/screens/session/question_screen.dart';
import 'package:backsolve/presentation/screens/session/session_end_screen.dart';
import 'package:backsolve/presentation/screens/session_setup/session_setup_screen.dart';
import 'package:backsolve/presentation/screens/shell/app_shell.dart';
import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/answer_pill.dart';
import 'package:backsolve/presentation/widgets/category_picker.dart';
import 'package:backsolve/presentation/widgets/keypad.dart';
import 'package:backsolve/presentation/widgets/primary_button.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_monotonic_clock.dart';
import '../support/recording_answer_feedback.dart';

/// Every entry point opens a real session, and categories without questions
/// fall back gracefully (US7 scenarios 1–7, FR-003–FR-006, FR-036).
void main() {
  late AppDatabase db;
  final now = DateTime(2026, 9, 16, 15, 30);

  /// The three categories with questions (FR-002).
  const contentIds = {'percentages', 'growth_cagr', 'margins_breakeven'};

  /// The five without, as the picker names them.
  const soonNames = [
    'Multiplication',
    'Division & Ratios',
    'Fractions\nto %',
    'Big Numbers',
    'Estimation',
  ];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => now).seedIfEmpty();
  });

  tearDown(() => db.close());

  /// Pumps the app on Home with seeded randomness, a still answering clock
  /// and recorded sounds, runs [body], then returns the shared router to
  /// Home and disposes the tree so drift's cleanup timer fires in the test.
  Future<void> onApp(WidgetTester tester, Future<void> Function() body) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => now),
          randomProvider.overrideWithValue(Random(42)),
          monotonicClockProvider.overrideWithValue(FakeMonotonicClock().now),
          answerFeedbackProvider.overrideWithValue(RecordingAnswerFeedback()),
          // Answers step through feedback by hand.
          autoAdvanceDelayProvider.overrideWithValue(null),
        ],
        child: const BacksolveApp(),
      ),
    );
    await tester.pumpAndSettle();
    try {
      await body();
    } finally {
      appRouter.go(AppRoutes.homePath);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      // A duration is needed: a plain pump() only flushes microtasks.
      await tester.pump(const Duration(milliseconds: 1));
    }
  }

  /// Direct database reads run outside the fake-async zone of the test.
  Future<int> sessionCount(WidgetTester tester) async =>
      (await tester.runAsync(() => SessionRepository(db).countAll()))!;

  /// The config the open question screen was pushed with.
  SessionConfig openConfig() =>
      SessionRouteParams.decode(appRouter.state.uri.queryParameters)!;

  /// The live session behind the open question screen.
  LiveSession liveSession(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(QuestionScreen)),
  ).read(liveSessionControllerProvider(openConfig())).session;

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Answers [count] questions correctly and returns their categories.
  Future<Set<String>> answerCategories(WidgetTester tester, int count) async {
    final seen = <String>{};
    for (var i = 0; i < count; i++) {
      final question = liveSession(tester).question;
      seen.add(question.categoryId);
      for (final c in question.displayAnswer.replaceAll(',', '').split('')) {
        await tapVisible(
          tester,
          find.descendant(of: find.byType(Keypad), matching: find.text(c)),
        );
      }
      await tapVisible(tester, find.byType(PrimaryButton)); // Submit
      await tapVisible(tester, find.byType(PrimaryButton)); // Next question
    }
    return seen;
  }

  /// Opens the end-session sheet and taps "End session".
  Future<void> endSession(WidgetTester tester) async {
    await tapVisible(tester, find.bySemanticsLabel('Back'));
    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();
  }

  /// The question screen is gone without the placeholder: the session was
  /// cancelled, not finished.
  void expectCancelled() {
    expect(find.byType(QuestionScreen), findsNothing);
    expect(find.byType(SessionEndScreen), findsNothing);
  }

  Future<void> openSetup(WidgetTester tester, Map<String, String> query) async {
    appRouter.pushNamed(AppRoutes.sessionSetup, queryParameters: query);
    await tester.pumpAndSettle();
  }

  Finder pickerCard(String name) => find.descendant(
    of: find.byType(CategoryPicker),
    matching: find.text(name),
  );

  VoidCallback? startCallback(WidgetTester tester) => tester
      .widget<PrimaryButton>(
        find.widgetWithText(PrimaryButton, 'Start session'),
      )
      .onPressed;

  testWidgets('Home play opens "Mixed Categories (Timed)", exact, with '
      'questions only from the three content categories (scenario 1)', (
    tester,
  ) async {
    await onApp(tester, () async {
      final before = await sessionCount(tester);
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(QuestionScreen), findsOneWidget);
      expect(find.text('Mixed Categories (Timed)'), findsOneWidget);
      expect(find.widgetWithText(AnswerModePill, 'Exact'), findsOneWidget);
      expect(openConfig().type, SessionType.timed);
      expect(
        openConfig().difficulty,
        const AdaptiveDifficultySetting(DifficultyLevel.l4),
      );
      expect(await sessionCount(tester), before + 1);

      final categories = await answerCategories(tester, 12);
      expect(contentIds.containsAll(categories), isTrue, reason: '$categories');
    });
  });

  testWidgets('the Practice cards open sessions with their defaults; Weak '
      'spots draws only from its content categories (scenario 2)', (
    tester,
  ) async {
    await onApp(tester, () async {
      final before = await sessionCount(tester);
      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All categories'));
      await tester.pumpAndSettle();
      expect(find.text('Mixed Categories (Timed)'), findsOneWidget);
      expect(openConfig().presetKind, PresetKind.all);

      appRouter.go(AppRoutes.practicePath);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weakest categories'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionScreen), findsOneWidget);
      expect(find.text('Question answering is coming soon'), findsNothing);
      expect(openConfig().presetKind, PresetKind.weakest);
      // Seeded weakest: Growth & CAGR, Margins & Breakeven, Estimation.
      expect(openConfig().categoryIds, contains('estimation'));
      final categories = await answerCategories(tester, 10);
      expect(
        {'growth_cagr', 'margins_breakeven'}.containsAll(categories),
        isTrue,
        reason: '$categories',
      );
      expect(await sessionCount(tester), before + 2);
    });
  });

  testWidgets('Session Setup Start opens a content category and shows coming '
      'soon for one without, recording nothing (scenario 3)', (tester) async {
    await onApp(tester, () async {
      final before = await sessionCount(tester);
      await openSetup(tester, {
        SessionSetupParams.mode: 'category',
        SessionSetupParams.category: 'big_numbers',
      });
      await tester.tap(find.text('Start session'));
      await tester.pumpAndSettle();
      expect(find.text('Question answering is coming soon'), findsOneWidget);
      expect(find.byType(QuestionScreen), findsNothing);
      expect(await sessionCount(tester), before);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      appRouter.go(AppRoutes.homePath);
      await tester.pumpAndSettle();
      await openSetup(tester, {
        SessionSetupParams.mode: 'category',
        SessionSetupParams.category: 'growth_cagr',
      });
      await tester.tap(find.text('Start session'));
      await tester.pumpAndSettle();
      expect(find.text('Growth & CAGR (Timed)'), findsOneWidget);
      expect(await sessionCount(tester), before + 1);
    });
  });

  testWidgets('Weak spots whose categories all lack questions shows coming '
      'soon and starts nothing (scenario 6)', (tester) async {
    // Perfect accuracy takes the content categories out of the weakest
    // three: Estimation, Division & Ratios and Fractions to % remain.
    await tester.runAsync(
      () =>
          (db.update(db.categories)
                ..where((c) => c.id.isIn(contentIds.toList())))
              .write(const CategoriesCompanion(accuracy: Value(100))),
    );
    await onApp(tester, () async {
      final before = await sessionCount(tester);
      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weakest categories'));
      await tester.pumpAndSettle();
      expect(find.text('Question answering is coming soon'), findsOneWidget);
      expect(find.byType(QuestionScreen), findsNothing);
      expect(await sessionCount(tester), before);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
    });
  });

  testWidgets('the custom picker greys out the five categories without '
      'questions: "SOON", no taps; the three others toggle (scenario 4, '
      'FR-005)', (tester) async {
    await onApp(tester, () async {
      await openSetup(tester, {SessionSetupParams.mode: 'custom'});
      expect(find.text('SOON'), findsNWidgets(5));

      for (final name in soonNames) {
        final card = pickerCard(name);
        expect(card, findsOneWidget, reason: name);
        expect(
          find.ancestor(
            of: card,
            matching: find.byWidgetPredicate(
              (w) => w is Opacity && w.opacity == AppOpacity.disabled,
            ),
          ),
          findsOneWidget,
          reason: '$name is greyed out',
        );
        await tapVisible(tester, card);
        expect(startCallback(tester), isNull, reason: '$name not selected');
      }

      for (final name in [
        'Percentages',
        'Growth & CAGR',
        'Margins & Breakeven',
      ]) {
        await tapVisible(tester, pickerCard(name));
        expect(startCallback(tester), isNotNull, reason: '$name selected');
        await tapVisible(tester, pickerCard(name));
        expect(startCallback(tester), isNull, reason: '$name deselected');
      }
    });
  });

  testWidgets('a custom selection of two is "Mixed Categories (…)" and draws '
      'only from those two; a selection of one carries its name '
      '(scenario 5)', (tester) async {
    await onApp(tester, () async {
      final before = await sessionCount(tester);
      await openSetup(tester, {SessionSetupParams.mode: 'custom'});
      await tapVisible(tester, pickerCard('Percentages'));
      await tapVisible(tester, pickerCard('Margins & Breakeven'));
      await tapVisible(tester, find.text('Start session'));
      expect(find.text('Mixed Categories (Timed)'), findsOneWidget);
      final categories = await answerCategories(tester, 10);
      expect(
        {'percentages', 'margins_breakeven'}.containsAll(categories),
        isTrue,
        reason: '$categories',
      );

      appRouter.go(AppRoutes.homePath);
      await tester.pumpAndSettle();
      await openSetup(tester, {SessionSetupParams.mode: 'custom'});
      await tapVisible(tester, pickerCard('Growth & CAGR'));
      await tapVisible(tester, find.text('Fixed Set'));
      await tapVisible(tester, find.text('Start session'));
      expect(find.text('Growth & CAGR (Fixed)'), findsOneWidget);
      expect(await sessionCount(tester), before + 2);
    });
  });

  testWidgets('End session cancels a fixed or timed session back to the tab '
      'it was started from, with no placeholder: Home, or Practice also past '
      'Session Setup', (tester) async {
    await onApp(tester, () async {
      // Home's play: a timed session, one answer in.
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      await answerCategories(tester, 1);
      await endSession(tester);
      expectCancelled();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(AppShell), findsOneWidget, reason: 'with the nav bar');
      expect(appRouter.state.uri.path, AppRoutes.homePath);

      // A Practice quick start.
      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All categories'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionScreen), findsOneWidget);
      await endSession(tester);
      expectCancelled();
      expect(find.byType(PracticeScreen), findsOneWidget);
      expect(appRouter.state.uri.path, AppRoutes.practicePath);

      // Session Setup's Start (opened from Practice), in a fixed set: back
      // on the Practice tab, Session Setup closed too.
      await openSetup(tester, {
        SessionSetupParams.mode: 'category',
        SessionSetupParams.category: 'percentages',
      });
      await tapVisible(tester, find.text('Fixed Set'));
      await tapVisible(tester, find.text('Start session'));
      expect(find.text('Percentages (Fixed)'), findsOneWidget);
      await endSession(tester);
      expectCancelled();
      expect(find.byType(SessionSetupScreen), findsNothing);
      expect(find.byType(PracticeScreen), findsOneWidget);
      expect(find.byType(AppShell), findsOneWidget, reason: 'with the nav bar');
      expect(appRouter.state.uri.path, AppRoutes.practicePath);

      // System back from there does not reopen anything that was closed.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SessionSetupScreen), findsNothing);
      expect(find.byType(QuestionScreen), findsNothing);
    });
  });

  testWidgets('ending an open session shows the placeholder; Back to Home '
      'lands on Home with the tab bar, and system back does not return '
      '(scenario 7)', (tester) async {
    await onApp(tester, () async {
      await openSetup(tester, {
        SessionSetupParams.mode: 'category',
        SessionSetupParams.category: 'percentages',
      });
      await tapVisible(tester, find.text('Open'));
      await tapVisible(tester, find.text('Start session'));
      expect(find.text('Percentages (Open)'), findsOneWidget);
      await endSession(tester);
      expect(find.byType(SessionEndScreen), findsOneWidget);
      expect(find.byType(QuestionScreen), findsNothing);

      await tester.tap(find.text('Back to Home'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(AppShell), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SessionEndScreen), findsNothing);
      expect(find.byType(QuestionScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });
}
