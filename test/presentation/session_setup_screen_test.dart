import 'dart:math';

import 'package:backsolve/app.dart';
import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/repositories/quick_start_repository.dart';
import 'package:backsolve/data/repositories/session_repository.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/navigation/app_router.dart';
import 'package:backsolve/presentation/navigation/app_routes.dart';
import 'package:backsolve/presentation/providers/database_providers.dart';
import 'package:backsolve/presentation/providers/session_runtime_providers.dart';
import 'package:backsolve/presentation/screens/session/question_screen.dart';
import 'package:backsolve/presentation/screens/session_setup/session_setup_screen.dart';
import 'package:backsolve/presentation/screens/shell/app_shell.dart';
import 'package:backsolve/presentation/widgets/category_picker.dart';
import 'package:backsolve/presentation/widgets/primary_button.dart';
import 'package:backsolve/presentation/widgets/segmented_control.dart';
import 'package:backsolve/presentation/widgets/session_type_card.dart';
import 'package:backsolve/presentation/widgets/setup_back_button.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_monotonic_clock.dart';
import '../support/recording_answer_feedback.dart';

/// Session Setup on a seeded in-memory database (US2 title, US3). Seeded
/// levels: Margins & Breakeven L3; all eight categories average 3.5 → L4.
void main() {
  late AppDatabase db;
  final now = DateTime(2026, 9, 16, 15, 30);

  const marginsKey = {
    SessionSetupParams.mode: 'category',
    SessionSetupParams.category: 'margins_breakeven',
  };
  const percentagesKey = {
    SessionSetupParams.mode: 'category',
    SessionSetupParams.category: 'percentages',
  };
  // A registered category without question templates (feature 003 FR-002).
  const bigNumbersKey = {
    SessionSetupParams.mode: 'category',
    SessionSetupParams.category: 'big_numbers',
  };
  const adaptiveL3 = 'Starts at L3, Fast/right moves up, wrong moves down.';
  const adaptiveL4 = 'Starts at L4, Fast/right moves up, wrong moves down.';
  const estimationHelper =
      'Answers must match within ±2% of the actual answer.';

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => now).seedIfEmpty();
  });

  tearDown(() => db.close());

  /// Pumps the app and pushes Session Setup with [query], runs [body], then
  /// returns the shared router to Home and disposes the tree with one more
  /// pump so drift's stream-cleanup timer fires inside the test zone.
  Future<void> onSetup(
    WidgetTester tester,
    Map<String, String> query,
    Future<void> Function() body, {
    Size size = const Size(360, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => now),
          randomProvider.overrideWithValue(Random(42)),
          monotonicClockProvider.overrideWithValue(FakeMonotonicClock().now),
          answerFeedbackProvider.overrideWithValue(RecordingAnswerFeedback()),
        ],
        child: const BacksolveApp(),
      ),
    );
    await tester.pumpAndSettle();
    appRouter.pushNamed(AppRoutes.sessionSetup, queryParameters: query);
    await tester.pumpAndSettle();
    try {
      await body();
    } finally {
      appRouter.go(AppRoutes.homePath);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      // A duration is needed: a plain pump() only flushes microtasks and
      // would leave the zero-duration cleanup timers queued.
      await tester.pump(const Duration(milliseconds: 1));
    }
  }

  bool isSelected(WidgetTester tester, String title) => tester
      .widget<SessionTypeCard>(find.widgetWithText(SessionTypeCard, title))
      .selected;

  DifficultyLevel? selectedDifficulty(WidgetTester tester) => tester
      .widget<SegmentedControl<DifficultyLevel?>>(
        find.byType(SegmentedControl<DifficultyLevel?>),
      )
      .selected;

  AnswerMode selectedAnswerMode(WidgetTester tester) => tester
      .widget<SegmentedControl<AnswerMode>>(
        find.byType(SegmentedControl<AnswerMode>),
      )
      .selected;

  VoidCallback? startCallback(WidgetTester tester) => tester
      .widget<PrimaryButton>(
        find.widgetWithText(PrimaryButton, 'Start session'),
      )
      .onPressed;

  /// Direct database reads run outside the fake-async zone of the test.
  Future<int> sessionCount(WidgetTester tester) async =>
      (await tester.runAsync(() => SessionRepository(db).countAll()))!;

  Future<Session> newestSession(WidgetTester tester) async {
    final sessions = await tester.runAsync(
      () => SessionRepository(db).watchAll().first,
    );
    return sessions!.first;
  }

  testWidgets('opens for a category with every element of session_setup.png '
      'and the spec defaults (FR-019, FR-021–FR-023, US2 scenario 5)', (
    tester,
  ) async {
    await onSetup(tester, marginsKey, () async {
      expect(find.byType(SetupBackButton), findsOneWidget);
      expect(find.text('Margins & Breakeven'), findsOneWidget);

      expect(find.text('SESSION TYPE'), findsOneWidget);
      expect(find.text('Timed Session'), findsOneWidget);
      expect(find.text('60 seconds'), findsOneWidget);
      expect(find.text('Fixed Set'), findsOneWidget);
      expect(find.text('20 questions, no clock'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('Practice until you stop'), findsOneWidget);
      expect(isSelected(tester, 'Timed Session'), isTrue);
      expect(isSelected(tester, 'Fixed Set'), isFalse);
      expect(isSelected(tester, 'Open'), isFalse);

      expect(find.text('DIFFICULTY'), findsOneWidget);
      for (final label in ['Adaptive', 'L1', 'L2', 'L3', 'L4', 'L5']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(selectedDifficulty(tester), isNull, reason: 'adaptive');
      expect(find.text(adaptiveL3), findsOneWidget);

      expect(find.text('ANSWERS'), findsOneWidget);
      expect(find.text('Exact'), findsOneWidget);
      expect(find.text('Estimation'), findsOneWidget);
      expect(selectedAnswerMode(tester), AnswerMode.exact);
      expect(find.text('Answers must match exactly.'), findsOneWidget);

      expect(find.text('Start session'), findsOneWidget);
      expect(startCallback(tester), isNotNull, reason: 'Start enabled');
      expect(tester.takeException(), isNull, reason: 'no overflow');
    });
  });

  testWidgets('each choice updates its selection and helper line (US3 '
      'scenarios 1–4, quickstart step 6)', (tester) async {
    await onSetup(tester, marginsKey, () async {
      await tester.tap(find.text('Fixed Set'));
      await tester.pumpAndSettle();
      expect(isSelected(tester, 'Fixed Set'), isTrue);
      expect(isSelected(tester, 'Timed Session'), isFalse);

      await tester.tap(find.text('L2'));
      await tester.pumpAndSettle();
      expect(selectedDifficulty(tester), DifficultyLevel.l2);
      expect(
        find.text('Every question is at L2. Never moves up or down.'),
        findsOneWidget,
      );
      expect(find.text(adaptiveL3), findsNothing);

      await tester.tap(find.text('Estimation'));
      await tester.pumpAndSettle();
      expect(selectedAnswerMode(tester), AnswerMode.estimation);
      expect(find.text(estimationHelper), findsOneWidget);
      expect(find.text('Answers must match exactly.'), findsNothing);

      await tester.tap(find.text('Adaptive'));
      await tester.pumpAndSettle();
      expect(selectedDifficulty(tester), isNull);
      expect(find.text(adaptiveL3), findsOneWidget);
    });
  });

  // The Difficulty helper's one-line rendering is checked with the real
  // Roboto in `helper_text_test.dart`: the font `flutter test` falls back
  // to is much wider than Roboto and wraps these lines where no device
  // does, so line counts cannot be asserted here.

  testWidgets('Start persists the chosen configuration and opens the question '
      'screen above the shell (FR-025; feature 003 FR-006, FR-007, US1 '
      'scenario 1)', (tester) async {
    await onSetup(tester, percentagesKey, () async {
      final before = await sessionCount(tester);
      await tester.tap(find.text('Fixed Set'));
      await tester.tap(find.text('L2'));
      await tester.tap(find.text('Estimation'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start session'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing, reason: 'no tab bar');
      expect(find.text('Question answering is coming soon'), findsNothing);
      expect(find.text('Percentages (Fixed)'), findsOneWidget);
      expect(find.text('1 of 20'), findsOneWidget);
      expect(find.text('19 left'), findsOneWidget);
      expect(find.text('LEVEL 2'), findsOneWidget);
      expect(find.text('Type your answer here'), findsOneWidget);
      expect(find.text('Estimation'), findsOneWidget, reason: 'mode pill');
      expect(
        tester
            .widget<PrimaryButton>(find.widgetWithText(PrimaryButton, 'Submit'))
            .onPressed,
        isNull,
        reason: 'Submit disabled',
      );

      expect(await sessionCount(tester), before + 1);
      final session = await newestSession(tester);
      expect(session.startedAt, now);
      expect(session.endedAt, isNull);
      expect(session.result, isNull);
      expect(
        session.config,
        SessionConfig(
          type: SessionType.fixedSet,
          difficulty: const FixedDifficultySetting(DifficultyLevel.l2),
          answerMode: AnswerMode.estimation,
          categoryIds: const ['percentages'],
          presetKind: PresetKind.category,
        ),
      );
    });
  });

  testWidgets('Start on a category without questions still shows the '
      'placeholder, stores nothing, and dismissing it keeps the selections '
      '(feature 003 FR-004, FR-006; US3 scenario 6)', (tester) async {
    await onSetup(tester, bigNumbersKey, () async {
      final before = await sessionCount(tester);
      await tester.tap(find.text('Fixed Set'));
      await tester.tap(find.text('L2'));
      await tester.tap(find.text('Estimation'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start session'));
      await tester.pumpAndSettle();
      expect(find.text('Question answering is coming soon'), findsOneWidget);
      expect(find.byType(QuestionScreen), findsNothing);
      expect(await sessionCount(tester), before, reason: 'no record');

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.text('Question answering is coming soon'), findsNothing);
      expect(find.byType(SessionSetupScreen), findsOneWidget);
      expect(isSelected(tester, 'Fixed Set'), isTrue);
      expect(
        find.text('Every question is at L2. Never moves up or down.'),
        findsOneWidget,
      );
      expect(find.text(estimationHelper), findsOneWidget);
      expect(startCallback(tester), isNotNull, reason: 'usable again');
    });
  });

  testWidgets('the defaults persist an adaptive session starting at the '
      "category's level (FR-022, FR-025)", (tester) async {
    await onSetup(tester, marginsKey, () async {
      await tester.tap(find.text('Start session'));
      await tester.pumpAndSettle();
      final session = await newestSession(tester);
      expect(session.config.type, SessionType.timed);
      expect(
        session.config.difficulty,
        const AdaptiveDifficultySetting(DifficultyLevel.l3),
      );
      expect(session.config.answerMode, AnswerMode.exact);
      expect(find.text('Margins & Breakeven (Timed)'), findsOneWidget);
      expect(find.text('LEVEL 3'), findsOneWidget);
    });
  });

  testWidgets('selections survive a rotation but reset when the screen is '
      'reopened (FR-026)', (tester) async {
    await onSetup(tester, marginsKey, () async {
      await tester.tap(find.text('Open'));
      await tester.tap(find.text('L5'));
      await tester.pumpAndSettle();

      tester.view.physicalSize = const Size(800, 360);
      await tester.pumpAndSettle();
      expect(isSelected(tester, 'Open'), isTrue);
      expect(selectedDifficulty(tester), DifficultyLevel.l5);
      expect(tester.takeException(), isNull, reason: 'landscape overflow');
      tester.view.physicalSize = const Size(360, 800);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(SetupBackButton));
      await tester.pumpAndSettle();
      expect(find.byType(SessionSetupScreen), findsNothing);

      appRouter.pushNamed(AppRoutes.sessionSetup, queryParameters: marginsKey);
      await tester.pumpAndSettle();
      expect(isSelected(tester, 'Timed Session'), isTrue);
      expect(isSelected(tester, 'Open'), isFalse);
      expect(selectedDifficulty(tester), isNull);
      expect(find.text(adaptiveL3), findsOneWidget);
    });
  });

  /// The saved quick start settings, read outside the fake-async zone.
  Future<Map<PresetKind, QuickStartSettings>> savedSettings(
    WidgetTester tester,
  ) async =>
      (await tester.runAsync(() => QuickStartRepository(db).watchAll().first))!;

  testWidgets('a mixed preset lists the categories covered, starts at the '
      'overall level, and saves its settings instead of starting (FR-019, '
      'FR-035, US4 scenario 4; quick start settings, 2026-12-01)', (
    tester,
  ) async {
    await onSetup(tester, {SessionSetupParams.mode: 'all'}, () async {
      expect(find.text('All categories'), findsOneWidget);
      expect(
        find.text(
          'Percentages · Multiplication · Division & Ratios · Fractions to % '
          '· Growth & CAGR · Margins & Breakeven · Big Numbers · Estimation',
        ),
        findsOneWidget,
      );
      expect(find.text(adaptiveL4), findsOneWidget);
      expect(find.text('Start session'), findsNothing);
      expect(
        find.widgetWithText(PrimaryButton, 'Save settings'),
        findsOneWidget,
      );

      final sessionsBefore = await sessionCount(tester);
      await tester.tap(find.text('Fixed Set'));
      await tester.tap(find.text('L2'));
      await tester.tap(find.text('Estimation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save settings'));
      await tester.pumpAndSettle();

      expect(find.byType(SessionSetupScreen), findsNothing, reason: 'closed');
      expect(find.byType(QuestionScreen), findsNothing, reason: 'no session');
      expect(await sessionCount(tester), sessionsBefore);
      expect(await savedSettings(tester), {
        PresetKind.all: const QuickStartSettings(
          type: SessionType.fixedSet,
          fixedLevel: DifficultyLevel.l2,
          answerMode: AnswerMode.estimation,
        ),
        PresetKind.weakest: QuickStartSettings.defaults,
      });

      // Reopened, it shows what was saved; leaving without saving keeps it.
      appRouter.pushNamed(
        AppRoutes.sessionSetup,
        queryParameters: {SessionSetupParams.mode: 'all'},
      );
      await tester.pumpAndSettle();
      expect(isSelected(tester, 'Fixed Set'), isTrue);
      expect(selectedDifficulty(tester), DifficultyLevel.l2);
      expect(selectedAnswerMode(tester), AnswerMode.estimation);
      await tester.tap(find.text('Open'));
      await tester.tap(find.byType(SetupBackButton));
      await tester.pumpAndSettle();
      expect(
        (await savedSettings(tester))[PresetKind.all]!.type,
        SessionType.fixedSet,
      );
    });
  });

  testWidgets('Weak spots saves its own settings, apart from Mixed session', (
    tester,
  ) async {
    await onSetup(tester, {SessionSetupParams.mode: 'weakest'}, () async {
      expect(find.text('Weakest categories'), findsOneWidget);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SessionSetupScreen), findsNothing);
      expect(await savedSettings(tester), {
        PresetKind.all: QuickStartSettings.defaults,
        PresetKind.weakest: const QuickStartSettings(
          type: SessionType.open,
          fixedLevel: null,
          answerMode: AnswerMode.exact,
        ),
      });
    });
  });

  testWidgets('custom mode opens with no categories: Start is disabled and '
      'the helper shows the overall level (FR-020, edge case)', (tester) async {
    await onSetup(tester, {SessionSetupParams.mode: 'custom'}, () async {
      expect(find.text('Custom session'), findsOneWidget);
      expect(find.textContaining(' · '), findsNothing, reason: 'no names');
      expect(startCallback(tester), isNull, reason: 'Start disabled');
      expect(find.text(adaptiveL4), findsOneWidget);
    });
  });

  testWidgets('selecting categories never moves the picker: custom shows no '
      'category line (user request, 2026-09-24)', (tester) async {
    await onSetup(tester, {SessionSetupParams.mode: 'custom'}, () async {
      final picker = tester.getRect(find.byType(CategoryPicker));
      final firstCard = tester.getRect(
        find.descendant(
          of: find.byType(CategoryPicker),
          matching: find.text('Percentages'),
        ),
      );

      for (final name in [
        'Percentages',
        'Growth & CAGR',
        'Margins & Breakeven',
      ]) {
        await tester.tap(
          find.descendant(
            of: find.byType(CategoryPicker),
            matching: find.text(name),
          ),
        );
        await tester.pumpAndSettle();
      }

      // A line listing the selection would push the whole grid down a row.
      expect(find.textContaining(' · '), findsNothing);
      expect(tester.getRect(find.byType(CategoryPicker)), picker);
      expect(
        tester.getRect(
          find.descendant(
            of: find.byType(CategoryPicker),
            matching: find.text('Percentages'),
          ),
        ),
        firstCard,
      );
    });
  });

  testWidgets('an unknown category shows the Unknown preset page instead of '
      'crashing (contracts/routes.md)', (tester) async {
    await onSetup(
      tester,
      {SessionSetupParams.mode: 'category', SessionSetupParams.category: 'x'},
      () async {
        expect(find.text('Unknown session preset'), findsOneWidget);
        expect(find.text('SESSION TYPE'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
