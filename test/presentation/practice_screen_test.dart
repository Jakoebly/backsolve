import 'dart:async';
import 'dart:math';

import 'package:backsolve/app.dart';
import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/navigation/app_router.dart';
import 'package:backsolve/presentation/navigation/app_routes.dart';
import 'package:backsolve/presentation/navigation/session_route_params.dart';
import 'package:backsolve/presentation/providers/category_providers.dart';
import 'package:backsolve/presentation/providers/database_providers.dart';
import 'package:backsolve/presentation/providers/session_preset_provider.dart';
import 'package:backsolve/presentation/providers/session_runtime_providers.dart';
import 'package:backsolve/presentation/screens/practice/practice_screen.dart';
import 'package:backsolve/presentation/screens/session/question_screen.dart';
import 'package:backsolve/presentation/screens/session_setup/session_setup_screen.dart';
import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/data/repositories/session_repository.dart';
import 'package:backsolve/presentation/widgets/play_button.dart';
import 'package:backsolve/presentation/widgets/practice_category_card.dart';
import 'package:backsolve/presentation/widgets/practice_quick_start_card.dart';
import 'package:backsolve/presentation/widgets/setup_back_button.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_monotonic_clock.dart';
import '../support/recording_answer_feedback.dart';

/// Practice on a seeded in-memory database. The expected names are the
/// category rows of `lib/data/seed/seed_data.dart`, in display order.
///
/// These run in the test font, whose glyphs are far wider than Roboto's,
/// so names may wrap here where no device wraps them; heights and the fit
/// are checked in real Roboto by `practice_layout_test.dart`.
void main() {
  late AppDatabase db;
  final now = DateTime(2026, 9, 16, 15, 30);

  /// The seeded category names, in display order.
  const expectedNames = [
    'Percentages',
    'Multiplication',
    'Division & Ratios',
    'Growth & CAGR',
    'Margins & Breakeven',
    'Big Numbers',
  ];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => now).seedIfEmpty();
  });

  tearDown(() => db.close());

  /// Pumps the app, switches to Practice, runs [body], then returns the
  /// shared router to Home and disposes the tree with one more pump so
  /// drift's stream-cleanup timer fires inside the test zone.
  ///
  /// [overrides] are added to the usual ones, e.g. to hold a provider in
  /// its loading state.
  Future<void> onPractice(
    WidgetTester tester,
    Future<void> Function() body, {
    List<Override> overrides = const [],
  }) async {
    tester.view.physicalSize = const Size(360, 800);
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
          ...overrides,
        ],
        child: const BacksolveApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Practice'));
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

  /// The one active pill of the bottom bar.
  final activePill = find.byWidgetPredicate(
    (widget) =>
        widget is Container &&
        widget.decoration is BoxDecoration &&
        (widget.decoration! as BoxDecoration).color == AppColors.navActivePill,
  );

  /// The session records stored so far.
  Future<int> sessions(WidgetTester tester) async =>
      (await tester.runAsync(() => SessionRepository(db).countAll()))!;

  /// The quick start card titled [title].
  Finder quickStart(String title) =>
      find.widgetWithText(PracticeQuickStartCard, title);

  /// The settings pill of the quick start card titled [title], found by its
  /// semantics label.
  Finder pill(String title) => find.byWidgetPredicate(
    (widget) =>
        widget is Semantics && widget.properties.label == '$title settings',
  );

  /// The play circle of the quick start card titled [title].
  Finder playOf(String title) =>
      find.descendant(of: quickStart(title), matching: find.byType(PlayButton));

  /// The categories card.
  final categoryCard = find.byType(PracticeCategoryCard);

  /// Every category row (the Multiple categories row is the accent one).
  final categoryRows = find.byWidgetPredicate(
    (widget) => widget is PracticeCategoryRow && !widget.accent,
  );

  /// The category row labelled [name].
  Finder categoryRow(String name) => find.byWidgetPredicate(
    (widget) =>
        widget is PracticeCategoryRow && !widget.accent && widget.label == name,
  );

  /// The Multiple categories row.
  final multipleRow = find.byWidgetPredicate(
    (widget) => widget is PracticeCategoryRow && widget.accent,
  );

  /// Adds a category row after the seeded ones (outside the fake-async
  /// zone, where a direct database await would hang).
  Future<void> addCategory(
    WidgetTester tester,
    String id,
    String name,
    int displayOrder,
  ) => tester.runAsync(
    () => db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            name: name,
            displayOrder: displayOrder,
            level: 1,
            accuracy: 50,
            avgAnswerSeconds: 5,
            levelHistory: const [],
          ),
        ),
  );

  testWidgets('shows the title, the two quick start cards and the '
      'CATEGORIES card as in practice_list.png (FR-014, FR-017–FR-019, US3 '
      'scenarios 1–2)', (tester) async {
    await onPractice(tester, () async {
      expect(find.text('Practice'), findsNWidgets(2), reason: 'title + tab');
      expect(
        find.descendant(of: activePill, matching: find.text('Practice')),
        findsOneWidget,
        reason: 'Practice tab highlighted',
      );
      expect(find.text('Backsolve'), findsNothing);

      // The old sections are gone: no labels above the cards, no grid
      // divider.
      expect(find.text('PICK CATEGORIES'), findsNothing);
      expect(find.text('or'), findsNothing);
      expect(find.text('Custom session'), findsNothing);
      expect(find.text('Pick the categories to include'), findsNothing);
      expect(find.byIcon(Icons.checklist_rounded), findsNothing);
      expect(find.byIcon(Icons.shuffle), findsNothing);
      expect(find.byIcon(Icons.track_changes), findsNothing);

      // Title, All categories, Weakest categories, categories card, in
      // that order, all the same width.
      final title = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.data == 'Practice' &&
              widget.style == AppTextStyles.screenTitle,
        ),
      );
      final all = tester.getRect(quickStart('All categories'));
      final weakest = tester.getRect(quickStart('Weakest categories'));
      final card = tester.getRect(categoryCard);
      expect(all.top, title.bottom + AppSpacing.md);
      expect(weakest.top, all.bottom + AppSizes.practiceCardGap);
      expect(card.top, weakest.bottom + AppSizes.practiceCardGap);
      for (final rect in [all, weakest, card]) {
        expect(rect.left, AppSpacing.lg);
        expect(rect.right, 360 - AppSpacing.lg);
      }

      // The label sits inside the card, the first row right below it.
      final label = find.text('CATEGORIES');
      expect(
        find.descendant(of: categoryCard, matching: label),
        findsOneWidget,
      );
      final first = tester.getRect(categoryRows.first);
      expect(
        first.top,
        tester.getRect(label).bottom + AppSizes.categoryLabelGap,
      );

      // Multiple categories is the last row, after Big Numbers, in teal,
      // with a chevron and no other glyph or text.
      final multiple = tester.getRect(multipleRow);
      expect(
        multiple.top,
        moreOrLessEquals(
          tester.getRect(categoryRows.last).bottom + AppSpacing.xxs,
          epsilon: 0.01,
        ),
        reason: 'set xxs lower, as in the mockup',
      );
      expect(multiple.left, card.left, reason: 'full card width');
      expect(multiple.right, card.right, reason: 'full card width');
      Finder inMultiple(Finder finder) =>
          find.descendant(of: multipleRow, matching: finder);
      final multipleText = inMultiple(find.text('Multiple categories'));
      expect(multipleText, findsOneWidget);
      expect(tester.widget<Text>(multipleText).style!.color, AppColors.primary);
      expect(inMultiple(find.byIcon(Icons.chevron_right)), findsOneWidget);
      expect(inMultiple(find.byType(Icon)), findsOneWidget);
      expect(inMultiple(find.byType(Text)), findsOneWidget, reason: 'label');
      expect(tester.takeException(), isNull, reason: 'no overflow');
    });
  });

  testWidgets('lists the six seeded categories in order, one row each, '
      'names only (FR-016, US2 scenario 2)', (tester) async {
    await onPractice(tester, () async {
      final rows = tester
          .widgetList<PracticeCategoryRow>(categoryRows)
          .toList();
      expect(rows.map((row) => row.label), expectedNames);
      expect(rows.every((row) => row.divider), isTrue, reason: 'dividers');
      expect(
        tester.widget<PracticeCategoryRow>(multipleRow).divider,
        isFalse,
        reason: 'no line under the last row',
      );

      final card = tester.getRect(categoryCard);
      Rect? previous;
      for (final name in expectedNames) {
        final row = categoryRow(name);
        expect(row, findsOneWidget, reason: name);
        final rect = tester.getRect(row);
        // Stacked, each across the card's full width.
        if (previous != null) {
          expect(
            rect.top,
            moreOrLessEquals(previous.bottom, epsilon: 0.01),
            reason: name,
          );
        }
        expect(rect.left, card.left, reason: name);
        expect(rect.right, card.right, reason: name);
        expect(
          rect.height,
          greaterThanOrEqualTo(AppSizes.categoryRowHeight - 0.01),
          reason: name,
        );
        previous = rect;

        final chevron = find.descendant(
          of: row,
          matching: find.byIcon(Icons.chevron_right),
        );
        expect(chevron, findsOneWidget, reason: '$name chevron');
        final icon = tester.widget<Icon>(chevron);
        expect(icon.color, AppColors.primary, reason: '$name chevron colour');
        expect(icon.size, AppSizes.iconChevron, reason: '$name chevron size');
        final text = tester.widget<Text>(
          find.descendant(of: row, matching: find.text(name)),
        );
        expect(text.style, AppTextStyles.categoryRow, reason: name);
        expect(
          find.descendant(of: row, matching: find.byType(Text)),
          findsOneWidget,
          reason: '$name: no subtitle',
        );
      }
      expect(find.textContaining(RegExp(r'^Level \d')), findsNothing);
      expect(find.textContaining(RegExp(r'^\d+(\.\d)?s$')), findsNothing);
      expect(find.byIcon(Icons.signal_cellular_alt), findsNothing);
      expect(find.byIcon(Icons.timer), findsNothing);
      expect(tester.takeException(), isNull, reason: 'no overflow');
    });
  });

  testWidgets('each quick start card shows the bolt and QUICK START over its '
      'title, the play circle, and its settings pill with "Edit"', (
    tester,
  ) async {
    await onPractice(tester, () async {
      expect(find.text('Mixed session'), findsNothing);
      expect(find.text('Weak spots'), findsNothing);
      expect(find.text('QUICK START'), findsNWidgets(2));
      for (final (title, colour, overlineColour) in [
        ('All categories', AppColors.onPrimary, AppColors.onPrimary),
        ('Weakest categories', AppColors.ink, AppColors.textSecondary),
      ]) {
        final card = quickStart(title);
        Finder inCard(Finder finder) =>
            find.descendant(of: card, matching: finder);

        final text = inCard(find.text(title));
        expect(text, findsOneWidget, reason: title);
        final style = tester.widget<Text>(text).style!;
        expect(style.fontSize, AppTextStyles.cardTitle.fontSize);
        expect(style.fontWeight, AppTextStyles.cardTitle.fontWeight);
        expect(style.color, colour, reason: title);

        final overline = inCard(find.text('QUICK START'));
        expect(overline, findsOneWidget, reason: title);
        expect(
          tester.widget<Text>(overline).style!.color,
          overlineColour,
          reason: title,
        );
        final bolt = inCard(find.byIcon(Icons.bolt_rounded));
        expect(bolt, findsOneWidget, reason: title);
        expect(tester.widget<Icon>(bolt).color, overlineColour, reason: title);
        expect(
          tester.getRect(overline).bottom,
          lessThan(tester.getRect(text).top),
          reason: '$title: overline above the title',
        );
        expect(
          tester.getRect(bolt).right,
          lessThan(tester.getRect(overline).left),
          reason: '$title: bolt before the overline',
        );

        // The play circle on the right, the pill below everything else.
        final play = tester.getRect(playOf(title));
        expect(play.width, AppSizes.playCircleSm, reason: title);
        expect(play.left, greaterThan(tester.getRect(text).right));
        final strip = tester.getRect(pill(title));
        expect(strip.top, greaterThan(play.bottom), reason: title);
        expect(strip.top, greaterThan(tester.getRect(text).bottom));
        expect(
          find.descendant(of: pill(title), matching: find.text('Edit')),
          findsOneWidget,
          reason: title,
        );
        expect(
          find.descendant(of: pill(title), matching: find.byIcon(Icons.tune)),
          findsOneWidget,
          reason: title,
        );
        // Overline, title, summary and "Edit" are the card's only texts.
        expect(inCard(find.byType(Text)), findsNWidgets(4), reason: title);
      }
      expect(tester.takeException(), isNull, reason: 'no overflow');
    });
  });

  testWidgets('the whole quick start card starts a session, while its '
      'settings pill opens Session Setup instead', (tester) async {
    await onPractice(tester, () async {
      final before = await sessions(tester);

      // Anywhere on the card outside the pill starts the session.
      await tester.tap(find.text('All categories'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionScreen), findsOneWidget);
      expect(await sessions(tester), before + 1);
      // Back to Practice for the pill (the end-session flow is covered by
      // end_session_sheet_test.dart).
      appRouter.go(AppRoutes.practicePath);
      await tester.pumpAndSettle();

      // The pill sits deeper in the tree, so it wins its own taps: it is
      // added to the gesture arena first and takes the sweep.
      await tester.tap(pill('All categories'));
      await tester.pumpAndSettle();
      expect(find.text('SESSION TYPE'), findsOneWidget);
      expect(
        await sessions(tester),
        before + 1,
        reason: 'the pill must not start a session',
      );
    });
  });

  testWidgets("the settings pill edits the card's settings: Save settings "
      'closes Session Setup, the pill shows them, the card starts them, and '
      "Home's Mixed session follows", (tester) async {
    await onPractice(tester, () async {
      String summary(String title) {
        final card = tester.widget<PracticeQuickStartCard>(quickStart(title));
        // The pill shows exactly the card's summary.
        expect(
          find.descendant(of: pill(title), matching: find.text(card.summary)),
          findsOneWidget,
        );
        return card.summary;
      }

      expect(summary('All categories'), 'Timed · Adaptive · Exact');
      expect(summary('Weakest categories'), 'Timed · Adaptive · Exact');

      await tester.tap(pill('All categories'));
      await tester.pumpAndSettle();
      expect(find.text('Save settings'), findsOneWidget);
      expect(find.text('Start session'), findsNothing);
      for (final choice in ['Fixed Set', 'L2', 'Estimation']) {
        await tester.ensureVisible(find.text(choice));
        await tester.tap(find.text(choice));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Save settings'));
      await tester.pumpAndSettle();

      expect(find.byType(SessionSetupScreen), findsNothing);
      expect(find.byType(PracticeScreen), findsOneWidget);
      expect(summary('All categories'), 'Fixed · L2 · Estimation');
      expect(
        summary('Weakest categories'),
        'Timed · Adaptive · Exact',
        reason: 'Weakest categories apart',
      );

      await tester.tap(find.text('All categories'));
      await tester.pumpAndSettle();
      expect(find.text('Mixed Categories (Fixed)'), findsOneWidget);
      final config = SessionRouteParams.decode(
        appRouter.state.uri.queryParameters,
      )!;
      expect(config.type, SessionType.fixedSet);
      expect(
        config.difficulty,
        const FixedDifficultySetting(DifficultyLevel.l2),
      );
      expect(config.answerMode, AnswerMode.estimation);
      expect(config.presetKind, PresetKind.all);

      // Home's Mixed session is the same quick start.
      appRouter.go(AppRoutes.homePath);
      await tester.pumpAndSettle();
      expect(find.text('20 questions · fixed · L2'), findsOneWidget);
      await tester.tap(find.text('Mixed session'));
      await tester.pumpAndSettle();
      expect(find.text('Mixed Categories (Fixed)'), findsOneWidget);
    });
  });

  group('quick starts open real sessions (feature 003 US7 scenarios 2, 6)', () {
    testWidgets('All categories opens "Mixed Categories (Timed)" and records '
        'it', (tester) async {
      await onPractice(tester, () async {
        final before = await sessions(tester);
        await tester.tap(find.byIcon(Icons.play_arrow_rounded).first);
        await tester.pumpAndSettle();
        expect(find.byType(QuestionScreen), findsOneWidget);
        expect(find.text('Mixed Categories (Timed)'), findsOneWidget);
        expect(await sessions(tester), before + 1);
      });
    });

    testWidgets('Weakest categories opens a session on its content '
        'categories, with no warning, and records it', (tester) async {
      await onPractice(tester, () async {
        final before = await sessions(tester);
        // Seeded weakest: Division & Ratios, Growth & CAGR, Margins & Breakeven.
        await tester.tap(find.text('Weakest categories'));
        await tester.pumpAndSettle();
        expect(find.byType(QuestionScreen), findsOneWidget);
        expect(find.text('Mixed Categories (Timed)'), findsOneWidget);
        expect(find.text('Question answering is coming soon'), findsNothing);
        expect(await sessions(tester), before + 1);
      });
    });

    testWidgets('Weakest categories, when its categories all lack questions, '
        'shows coming soon and records nothing (FR-004)', (tester) async {
      // Perfect accuracy takes the three content categories out of the
      // weakest three: Division & Ratios, Big Numbers and Multiplication.
      await tester.runAsync(
        () =>
            (db.update(db.categories)..where(
                  (c) => c.id.isIn([
                    'percentages',
                    'growth_cagr',
                    'margins_breakeven',
                  ]),
                ))
                .write(const CategoriesCompanion(accuracy: Value(100))),
      );
      await onPractice(tester, () async {
        final before = await sessions(tester);
        await tester.tap(find.text('Weakest categories'));
        await tester.pumpAndSettle();
        expect(find.text('Question answering is coming soon'), findsOneWidget);
        expect(find.byType(QuestionScreen), findsNothing);
        expect(await sessions(tester), before);
        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();
      });
    });
  });

  testWidgets('a category row opens Session Setup titled with that '
      'category; back returns (FR-003)', (tester) async {
    await onPractice(tester, () async {
      await tester.ensureVisible(find.text('Margins & Breakeven'));
      await tester.tap(find.text('Margins & Breakeven'));
      await tester.pumpAndSettle();
      expect(find.byType(SessionSetupScreen), findsOneWidget);
      expect(find.text('Margins & Breakeven'), findsOneWidget);
      expect(categoryCard, findsNothing);
      expect(find.text('SESSION TYPE'), findsOneWidget);

      await tester.tap(find.byType(SetupBackButton));
      await tester.pumpAndSettle();
      expect(find.byType(SessionSetupScreen), findsNothing);
      expect(categoryCard, findsOneWidget);
      expect(categoryRows, findsNWidgets(6));
    });
  });

  testWidgets('Multiple categories opens Session Setup in custom mode '
      '(FR-004, US3 scenario 4)', (tester) async {
    await onPractice(tester, () async {
      await tester.ensureVisible(find.text('Multiple categories'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Multiple categories'));
      await tester.pumpAndSettle();
      expect(find.byType(SessionSetupScreen), findsOneWidget);
      expect(find.text('Custom session'), findsOneWidget);
      expect(find.text('Pick the categories to include'), findsNothing);
      expect(appRouter.state.uri.queryParameters, {
        SessionSetupParams.mode: 'custom',
      });
    });
  });

  group('quick start tap targets', () {
    testWidgets("each quick start card's body and play button start its "
        'session', (tester) async {
      Future<void> startFrom(
        WidgetTester tester,
        Finder target,
        void Function() expectSession,
      ) async {
        await onPractice(tester, () async {
          final before = await sessions(tester);
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(find.byType(QuestionScreen), findsOneWidget);
          expectSession();
          expect(await sessions(tester), before + 1);
          // Leave the session the way the other quick start tests do.
          appRouter.go(AppRoutes.practicePath);
          await tester.pumpAndSettle();
          expect(find.byType(PracticeScreen), findsOneWidget);
        });
      }

      void mixed() =>
          expect(find.text('Mixed Categories (Timed)'), findsOneWidget);
      void weakest() {}

      await startFrom(tester, find.text('All categories'), mixed);
      await startFrom(tester, playOf('All categories'), mixed);
      await startFrom(
        tester,
        find.descendant(
          of: quickStart('All categories'),
          matching: find.text('QUICK START'),
        ),
        mixed,
      );
      await startFrom(tester, find.text('Weakest categories'), weakest);
      await startFrom(tester, playOf('Weakest categories'), weakest);
    });

    testWidgets('Weakest categories with no content categories shows coming '
        'soon from the body and from the play button', (tester) async {
      // Perfect accuracy takes the three content categories out of the
      // weakest three, as in the coming-soon test above.
      await tester.runAsync(
        () =>
            (db.update(db.categories)..where(
                  (c) => c.id.isIn([
                    'percentages',
                    'growth_cagr',
                    'margins_breakeven',
                  ]),
                ))
                .write(const CategoriesCompanion(accuracy: Value(100))),
      );
      await onPractice(tester, () async {
        final before = await sessions(tester);
        for (final target in [
          find.text('Weakest categories'),
          playOf('Weakest categories'),
        ]) {
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(
            find.text('Question answering is coming soon'),
            findsOneWidget,
          );
          expect(find.byType(QuestionScreen), findsNothing);
          await tester.tap(find.text('Got it'));
          await tester.pumpAndSettle();
        }
        expect(await sessions(tester), before);
      });
    });

    testWidgets('each settings pill opens Session Setup in save mode for its '
        'own preset, at its left end, centre, "Edit" and chevron', (
      tester,
    ) async {
      await onPractice(tester, () async {
        final before = await sessions(tester);
        for (final (title, mode) in [
          ('All categories', 'all'),
          ('Weakest categories', 'weakest'),
        ]) {
          final rect = tester.getRect(pill(title));
          Offset centreOf(Finder finder) => tester.getCenter(
            find.descendant(of: pill(title), matching: finder),
          );
          for (final point in [
            // Inside the rounded end.
            rect.centerLeft + Offset(rect.height / 2, 0),
            rect.center,
            centreOf(find.text('Edit')),
            centreOf(find.byIcon(Icons.chevron_right)),
          ]) {
            await tester.tapAt(point);
            await tester.pumpAndSettle();
            final where = '$title at $point';
            expect(
              find.byType(SessionSetupScreen),
              findsOneWidget,
              reason: where,
            );
            expect(find.text('Save settings'), findsOneWidget, reason: where);
            expect(find.text('Start session'), findsNothing, reason: where);
            expect(appRouter.state.uri.queryParameters, {
              SessionSetupParams.mode: mode,
            }, reason: where);
            expect(await sessions(tester), before, reason: where);

            await tester.tap(find.byType(SetupBackButton));
            await tester.pumpAndSettle();
            expect(find.byType(PracticeScreen), findsOneWidget);
          }
        }
      });
    });

    testWidgets('a tap 1 dp above the pill starts the session, 1 dp inside '
        'its top edge opens Session Setup; one tap never does both', (
      tester,
    ) async {
      await onPractice(tester, () async {
        final before = await sessions(tester);
        final rect = tester.getRect(pill('All categories'));

        await tester.tapAt(Offset(rect.center.dx, rect.top - 1));
        await tester.pumpAndSettle();
        expect(await sessions(tester), before + 1);
        expect(find.byType(QuestionScreen), findsOneWidget);
        expect(find.byType(SessionSetupScreen), findsNothing);

        appRouter.go(AppRoutes.practicePath);
        await tester.pumpAndSettle();

        await tester.tapAt(Offset(rect.center.dx, rect.top + 1));
        await tester.pumpAndSettle();
        expect(await sessions(tester), before + 1, reason: 'no new record');
        expect(find.byType(SessionSetupScreen), findsOneWidget);
        expect(find.byType(QuestionScreen), findsNothing);
      });
    });

    testWidgets('while the presets load, both cards keep their shape and '
        'nothing reacts', (tester) async {
      final loadingSizes = <String, Size>{};
      await onPractice(
        tester,
        () async {
          final before = await sessions(tester);
          for (final title in ['All categories', 'Weakest categories']) {
            final card = tester.widget<PracticeQuickStartCard>(
              quickStart(title),
            );
            expect(card.summary, '', reason: title);
            expect(card.onStart, isNull, reason: title);
            expect(card.onEditSettings, isNull, reason: title);
            expect(
              tester.getSize(pill(title)).height,
              AppSizes.quickStartPillHeight,
              reason: title,
            );
            loadingSizes[title] = tester.getSize(quickStart(title));
          }

          for (final target in [
            find.text('All categories'),
            playOf('All categories'),
            pill('All categories'),
            find.text('Weakest categories'),
            playOf('Weakest categories'),
            pill('Weakest categories'),
          ]) {
            await tester.tap(target, warnIfMissed: false);
            await tester.pumpAndSettle();
            expect(appRouter.state.uri.path, AppRoutes.practicePath);
            expect(find.byType(SessionSetupScreen), findsNothing);
            expect(find.byType(QuestionScreen), findsNothing);
          }
          expect(await sessions(tester), before);
        },
        overrides: [
          sessionPresetProvider.overrideWith(
            (ref, key) => const AsyncValue.loading(),
          ),
        ],
      );

      // A ready card with the same title at the same width. Its summary is
      // one short word: the test font wraps the real summaries, and a ready
      // card rightly grows with its text.
      for (final (title, teal) in [
        ('All categories', true),
        ('Weakest categories', false),
      ]) {
        final loading = loadingSizes[title]!;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: loading.width,
                child: PracticeQuickStartCard(
                  title: title,
                  teal: teal,
                  summary: 'Timed',
                  onStart: () {},
                  onEditSettings: () {},
                ),
              ),
            ),
          ),
        );
        expect(
          tester.getSize(find.byType(PracticeQuickStartCard)),
          loading,
          reason: title,
        );
      }
    });
  });

  group('category rows', () {
    testWidgets('every category row opens Session Setup for its category, '
        'from the label, the chevron and the empty space between', (
      tester,
    ) async {
      final ids = (await tester.runAsync(
        () =>
            (db.select(db.categories)
                  ..orderBy([(c) => OrderingTerm.asc(c.displayOrder)]))
                .map((row) => row.id)
                .get(),
      ))!;
      expect(ids, hasLength(expectedNames.length));

      await onPractice(tester, () async {
        for (final (index, name) in expectedNames.indexed) {
          final row = categoryRow(name);
          final chevron = find.descendant(
            of: row,
            matching: find.byIcon(Icons.chevron_right),
          );
          for (final target in [
            () => tester.getCenter(
              find.descendant(of: row, matching: find.text(name)),
            ),
            () => tester.getCenter(chevron),
            // In the gap between the name and the chevron.
            () =>
                tester.getCenter(chevron) -
                const Offset(AppSizes.iconChevron / 2 + AppSpacing.xs / 2, 0),
          ]) {
            await tester.ensureVisible(row);
            await tester.pumpAndSettle();
            await tester.tapAt(target());
            await tester.pumpAndSettle();
            expect(
              find.byType(SessionSetupScreen),
              findsOneWidget,
              reason: name,
            );
            expect(appRouter.state.uri.queryParameters, {
              SessionSetupParams.mode: 'category',
              SessionSetupParams.category: ids[index],
            }, reason: name);

            await tester.tap(find.byType(SetupBackButton));
            await tester.pumpAndSettle();
            expect(find.byType(PracticeScreen), findsOneWidget);
          }
        }
      });
    });

    testWidgets('with seven categories the seventh row follows Big Numbers, '
        'before Multiple categories', (tester) async {
      await addCategory(tester, 'mental_math', 'Mental Math', 9);
      await onPractice(tester, () async {
        expect(categoryRows, findsNWidgets(7));
        final rows = tester
            .widgetList<PracticeCategoryRow>(categoryRows)
            .map((row) => row.label);
        expect(rows, [...expectedNames, 'Mental Math']);
        await tester.ensureVisible(multipleRow);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(multipleRow).top,
          moreOrLessEquals(
            tester.getRect(categoryRow('Mental Math')).bottom + AppSpacing.xxs,
            epsilon: 0.01,
          ),
        );
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('at text scale 2.0 the rows grow with their wrapped names '
        'and nothing overflows', (tester) async {
      // Practice on its own: in the test font the shell's bottom bar labels
      // overflow at 2.0, and the bar is not part of this screen.
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            clockProvider.overrideWithValue(() => now),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const PracticeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'no overflow');

      for (final name in [...expectedNames, 'Multiple categories']) {
        final row = name == 'Multiple categories'
            ? multipleRow
            : categoryRow(name);
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        final rect = tester.getRect(row);
        final text = tester.getRect(
          find.descendant(of: row, matching: find.text(name)),
        );
        expect(
          rect.height,
          greaterThan(AppSizes.categoryRowHeight),
          reason: name,
        );
        expect(text.top, greaterThan(rect.top), reason: name);
        expect(text.bottom, lessThan(rect.bottom), reason: name);
      }
      expect(tester.takeException(), isNull, reason: 'no overflow');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    });
  });

  group('Multiple categories', () {
    testWidgets('Multiple categories opens custom mode from its label and '
        'its chevron', (tester) async {
      await onPractice(tester, () async {
        final before = await sessions(tester);
        for (final target in [
          find.descendant(
            of: multipleRow,
            matching: find.text('Multiple categories'),
          ),
          find.descendant(
            of: multipleRow,
            matching: find.byIcon(Icons.chevron_right),
          ),
        ]) {
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(
            find.byType(SessionSetupScreen),
            findsOneWidget,
            reason: '$target',
          );
          expect(appRouter.state.uri.queryParameters, {
            SessionSetupParams.mode: 'custom',
          }, reason: '$target');
          expect(await sessions(tester), before, reason: '$target');

          await tester.tap(find.byType(SetupBackButton));
          await tester.pumpAndSettle();
          expect(find.byType(PracticeScreen), findsOneWidget);
        }
      });
    });

    testWidgets('while the categories load, the card keeps its label and '
        'Multiple categories still works', (tester) async {
      await onPractice(
        tester,
        () async {
          expect(categoryRows, findsNothing);
          expect(find.byType(CircularProgressIndicator), findsNothing);
          final label = tester.getRect(find.text('CATEGORIES'));
          final multiple = tester.getRect(multipleRow);
          expect(
            multiple.top,
            moreOrLessEquals(
              label.bottom + AppSizes.categoryLabelGap + AppSpacing.xxs,
              epsilon: 0.01,
            ),
          );

          await tester.tap(find.text('Multiple categories'));
          await tester.pumpAndSettle();
          expect(find.byType(SessionSetupScreen), findsOneWidget);
          expect(appRouter.state.uri.queryParameters, {
            SessionSetupParams.mode: 'custom',
          });
        },
        overrides: [
          categoriesProvider.overrideWith(
            (ref) => StreamController<List<Category>>().stream,
          ),
        ],
      );
    });
  });

  testWidgets("opening and leaving Practice's entries changes no stored data", (
    tester,
  ) async {
    // Rows as text: the generated `CategoryRow ==` compares the converted
    // level history list by identity, so two reads of the same data would
    // never be equal. `toString()` lists every field and every level change.
    Future<List<String>> snapshot() async => (await tester.runAsync(
      () async => <String>[
        for (final row in await db.select(db.categories).get()) '$row',
        for (final row in await db.select(db.quickStarts).get()) '$row',
        for (final row in await db.select(db.sessions).get()) '$row',
      ],
    ))!;

    await onPractice(tester, () async {
      final before = await snapshot();
      for (final target in [
        pill('All categories'),
        pill('Weakest categories'),
        categoryRow('Percentages'),
        multipleRow,
      ]) {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(find.byType(SessionSetupScreen), findsOneWidget);
        await tester.tap(find.byType(SetupBackButton));
        await tester.pumpAndSettle();
        expect(find.byType(PracticeScreen), findsOneWidget);
      }
      final after = await snapshot();
      expect(before, isNotEmpty);
      expect(after, before);
    });
  });
}
