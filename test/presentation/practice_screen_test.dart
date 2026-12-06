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
import 'package:backsolve/presentation/widgets/practice_quick_start_card.dart';
import 'package:backsolve/presentation/widgets/practice_tile.dart';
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
void main() {
  late AppDatabase db;
  final now = DateTime(2026, 9, 16, 15, 30);

  /// The seeded category names, in display order.
  const expectedCards = [
    'Percentages',
    'Multiplication',
    'Division & Ratios',
    'Fractions to %',
    'Growth & CAGR',
    'Margins & Breakeven',
    'Big Numbers',
    'Estimation',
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

  /// The quick start card labelled [title].
  Finder quickStart(String title) =>
      find.widgetWithText(PracticeQuickStartCard, title);

  /// The footer strip of the quick start card labelled [title], found by its
  /// semantics label.
  Finder strip(String title) => find.byWidgetPredicate(
    (widget) =>
        widget is Semantics && widget.properties.label == '$title settings',
  );

  /// The play circle of the quick start card labelled [title].
  Finder playOf(String title) =>
      find.descendant(of: quickStart(title), matching: find.byType(PlayButton));

  /// Every category tile (the Multiple categories tile has a leading icon).
  final categoryTiles = find.byWidgetPredicate(
    (widget) => widget is PracticeTile && widget.leadingIcon == null,
  );

  /// The category tile labelled [name].
  Finder categoryTile(String name) => find.byWidgetPredicate(
    (widget) =>
        widget is PracticeTile &&
        widget.leadingIcon == null &&
        widget.label == name,
  );

  /// The full-width Multiple categories tile.
  final multipleTile = find.byWidgetPredicate(
    (widget) => widget is PracticeTile && widget.leadingIcon == Icons.tune,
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

  testWidgets('shows the title and the PICK CATEGORIES section as in '
      'practice.png (FR-014, FR-017–FR-019, US3 scenarios 1–2)', (
    tester,
  ) async {
    await onPractice(tester, () async {
      expect(find.text('Practice'), findsNWidgets(2), reason: 'title + tab');
      expect(
        find.descendant(of: activePill, matching: find.text('Practice')),
        findsOneWidget,
        reason: 'Practice tab highlighted',
      );
      expect(find.text('Backsolve'), findsNothing);

      expect(find.text('PICK CATEGORIES'), findsOneWidget);
      expect(find.text('CATEGORIES'), findsNothing);
      expect(find.text('Custom session'), findsNothing);
      expect(find.text('Pick the categories to include'), findsNothing);
      expect(find.byIcon(Icons.checklist_rounded), findsNothing);

      // Nothing between the label and the first row.
      final label = tester.getRect(find.text('PICK CATEGORIES'));
      final first = tester.getRect(categoryTiles.first);
      expect(first.top, label.bottom + AppSpacing.xs);

      // The divider, then Multiple categories, below the grid.
      await tester.ensureVisible(multipleTile);
      await tester.pumpAndSettle();
      final or = tester.getRect(find.text('or'));
      final lastCategory = tester.getRect(categoryTiles.last);
      expect(or.top, greaterThan(lastCategory.bottom));
      final multiple = tester.getRect(multipleTile);
      expect(multiple.top, greaterThan(or.bottom));
      final grid = tester
          .getRect(categoryTiles.at(0))
          .expandToInclude(tester.getRect(categoryTiles.at(1)));
      expect(multiple.left, grid.left, reason: 'full content width');
      expect(multiple.right, grid.right, reason: 'full content width');

      Finder inMultiple(Finder finder) =>
          find.descendant(of: multipleTile, matching: finder);
      expect(inMultiple(find.byIcon(Icons.tune)), findsOneWidget);
      expect(inMultiple(find.text('Multiple categories')), findsOneWidget);
      expect(inMultiple(find.byIcon(Icons.chevron_right)), findsOneWidget);
      expect(
        inMultiple(find.byType(Text)),
        findsOneWidget,
        reason: 'no subtitle',
      );
    });
  });

  testWidgets('lists the eight seeded categories in order, names only '
      '(FR-016, US2 scenario 2)', (tester) async {
    await onPractice(tester, () async {
      final tiles = tester.widgetList<PracticeTile>(categoryTiles).toList();
      expect(tiles.map((tile) => tile.label), expectedCards);

      for (final name in expectedCards) {
        final tile = categoryTile(name);
        expect(tile, findsOneWidget, reason: name);
        final chevron = find.descendant(
          of: tile,
          matching: find.byIcon(Icons.chevron_right),
        );
        expect(chevron, findsOneWidget, reason: '$name chevron');
        expect(
          tester.widget<Icon>(chevron).color,
          AppColors.primary,
          reason: '$name chevron colour',
        );
      }
      expect(find.textContaining(RegExp(r'^Level \d')), findsNothing);
      expect(find.textContaining(RegExp(r'^\d+(\.\d)?s$')), findsNothing);
      expect(find.byIcon(Icons.signal_cellular_alt), findsNothing);
      expect(find.byIcon(Icons.timer), findsNothing);

      // Two columns: the first two tiles share a row, the third starts the
      // next one.
      final rects = [
        for (final tile in categoryTiles.evaluate())
          tester.getRect(find.byWidget(tile.widget)),
      ];
      expect(rects[0].top, rects[1].top);
      expect(rects[1].left, greaterThan(rects[0].right));
      expect(rects[2].top, greaterThan(rects[0].bottom));
      expect(rects[2].left, rects[0].left);
      expect(tester.takeException(), isNull, reason: 'no overflow');
    });
  });

  testWidgets("each quick start card shows one label in the tiles' style, "
      'centred beside its icon', (tester) async {
    await onPractice(tester, () async {
      expect(find.text('Mixed session'), findsNothing);
      expect(find.text('Your weakest categories'), findsNothing);
      for (final (label, icon, colour) in [
        ('All categories', Icons.shuffle, AppColors.onPrimary),
        ('Weak spots', Icons.track_changes, AppColors.ink),
      ]) {
        final card = quickStart(label);
        final text = find.descendant(of: card, matching: find.text(label));
        expect(text, findsOneWidget, reason: label);
        final style = tester.widget<Text>(text).style!;
        expect(style.fontSize, AppTextStyles.categoryName.fontSize);
        expect(style.fontWeight, AppTextStyles.categoryName.fontWeight);
        expect(style.color, colour, reason: label);
        // The label and the strip summary are the card's only texts.
        expect(
          find.descendant(of: card, matching: find.byType(Text)),
          findsNWidgets(2),
          reason: label,
        );
        final glyph = find.descendant(of: card, matching: find.byIcon(icon));
        expect(
          tester.getCenter(text).dy,
          moreOrLessEquals(tester.getCenter(glyph).dy, epsilon: 0.5),
          reason: '$label centred beside its icon',
        );
      }
    });
  });

  testWidgets('the whole quick start card starts a session, while its footer '
      'strip opens Session Setup instead', (tester) async {
    await onPractice(tester, () async {
      final before = await sessions(tester);

      // Anywhere on the card outside the strip starts the session.
      await tester.tap(find.text('All categories'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionScreen), findsOneWidget);
      expect(await sessions(tester), before + 1);
      // Back to Practice for the strip (the end-session flow is covered by
      // end_session_sheet_test.dart).
      appRouter.go(AppRoutes.practicePath);
      await tester.pumpAndSettle();

      // The strip sits deeper in the tree, so it wins its own taps: it is
      // added to the gesture arena first and takes the sweep.
      await tester.tap(strip('All categories'));
      await tester.pumpAndSettle();
      expect(find.text('SESSION TYPE'), findsOneWidget);
      expect(
        await sessions(tester),
        before + 1,
        reason: 'the strip must not start a session',
      );
    });
  });

  testWidgets("the footer strip edits the card's settings: Save settings "
      'closes Session Setup, the strip shows them, the card starts them, and '
      "Home's Mixed session follows", (tester) async {
    await onPractice(tester, () async {
      String summary(String title) {
        final card = tester.widget<PracticeQuickStartCard>(quickStart(title));
        // The strip shows exactly the card's summary.
        expect(
          find.descendant(of: strip(title), matching: find.text(card.summary)),
          findsOneWidget,
        );
        return card.summary;
      }

      expect(summary('All categories'), 'Timed · Adaptive · Exact');
      expect(summary('Weak spots'), 'Timed · Adaptive · Exact');

      await tester.tap(strip('All categories'));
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
        summary('Weak spots'),
        'Timed · Adaptive · Exact',
        reason: 'Weak spots apart',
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
    testWidgets('Mixed session opens "Mixed Categories (Timed)" and records '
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

    testWidgets('Weak spots opens a session on its content categories, with '
        'no warning, and records it', (tester) async {
      await onPractice(tester, () async {
        final before = await sessions(tester);
        // Seeded weakest: Growth & CAGR, Margins & Breakeven, Estimation.
        await tester.tap(find.text('Weak spots'));
        await tester.pumpAndSettle();
        expect(find.byType(QuestionScreen), findsOneWidget);
        expect(find.text('Mixed Categories (Timed)'), findsOneWidget);
        expect(find.text('Question answering is coming soon'), findsNothing);
        expect(await sessions(tester), before + 1);
      });
    });

    testWidgets('Weak spots whose categories all lack questions shows coming '
        'soon and records nothing (FR-004)', (tester) async {
      // Perfect accuracy takes the three content categories out of the
      // weakest three: Estimation, Division & Ratios and Fractions to %.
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
        await tester.tap(find.text('Weak spots'));
        await tester.pumpAndSettle();
        expect(find.text('Question answering is coming soon'), findsOneWidget);
        expect(find.byType(QuestionScreen), findsNothing);
        expect(await sessions(tester), before);
        await tester.tap(find.text('Got it'));
        await tester.pumpAndSettle();
      });
    });
  });

  testWidgets('a category tile opens Session Setup titled with that '
      'category; back returns (FR-003)', (tester) async {
    await onPractice(tester, () async {
      await tester.ensureVisible(find.text('Margins & Breakeven'));
      await tester.tap(find.text('Margins & Breakeven'));
      await tester.pumpAndSettle();
      expect(find.byType(SessionSetupScreen), findsOneWidget);
      expect(find.text('Margins & Breakeven'), findsOneWidget);
      expect(find.text('PICK CATEGORIES'), findsNothing);
      expect(find.text('SESSION TYPE'), findsOneWidget);

      await tester.tap(find.byType(SetupBackButton));
      await tester.pumpAndSettle();
      expect(find.byType(SessionSetupScreen), findsNothing);
      expect(find.text('PICK CATEGORIES'), findsOneWidget);
      expect(categoryTiles, findsNWidgets(8));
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
      void weak() {}

      await startFrom(tester, find.text('All categories'), mixed);
      await startFrom(tester, playOf('All categories'), mixed);
      await startFrom(tester, find.text('Weak spots'), weak);
      await startFrom(tester, playOf('Weak spots'), weak);
    });

    testWidgets('Weak spots with no content categories shows coming soon '
        'from the body and from the play button', (tester) async {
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
        for (final target in [find.text('Weak spots'), playOf('Weak spots')]) {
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

    testWidgets('each footer strip opens Session Setup in save mode for its '
        'own preset, at its left edge, centre and chevron', (tester) async {
      await onPractice(tester, () async {
        final before = await sessions(tester);
        for (final (title, mode) in [
          ('All categories', 'all'),
          ('Weak spots', 'weakest'),
        ]) {
          final rect = tester.getRect(strip(title));
          final chevron = tester.getCenter(
            find.descendant(
              of: strip(title),
              matching: find.byIcon(Icons.chevron_right),
            ),
          );
          for (final point in [
            rect.centerLeft + const Offset(4, 0),
            rect.center,
            chevron,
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

    testWidgets('a tap 1 dp above the strip starts the session, 1 dp below '
        'opens Session Setup; one tap never does both', (tester) async {
      await onPractice(tester, () async {
        final before = await sessions(tester);
        final rect = tester.getRect(strip('All categories'));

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
          for (final title in ['All categories', 'Weak spots']) {
            final card = tester.widget<PracticeQuickStartCard>(
              quickStart(title),
            );
            expect(card.summary, '', reason: title);
            expect(card.onStart, isNull, reason: title);
            expect(card.onEditSettings, isNull, reason: title);
            expect(
              tester.getSize(strip(title)).height,
              AppSizes.quickStartFooterHeight,
              reason: title,
            );
            loadingSizes[title] = tester.getSize(quickStart(title));
          }

          for (final target in [
            find.text('All categories'),
            playOf('All categories'),
            strip('All categories'),
            find.text('Weak spots'),
            playOf('Weak spots'),
            strip('Weak spots'),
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

      // A ready card with the same label at the same width. Its summary is
      // one short word: the test font wraps the real summaries, and a ready
      // card rightly grows with its text.
      for (final (title, icon, teal) in [
        ('All categories', Icons.shuffle, true),
        ('Weak spots', Icons.track_changes, false),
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
                  label: title,
                  icon: icon,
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

  group('category tiles', () {
    testWidgets('every category tile opens Session Setup for its category, '
        'from the label and from the chevron', (tester) async {
      final ids = (await tester.runAsync(
        () =>
            (db.select(db.categories)
                  ..orderBy([(c) => OrderingTerm.asc(c.displayOrder)]))
                .map((row) => row.id)
                .get(),
      ))!;
      expect(ids, hasLength(expectedCards.length));

      await onPractice(tester, () async {
        for (final (index, name) in expectedCards.indexed) {
          final tile = categoryTile(name);
          for (final target in [
            find.descendant(of: tile, matching: find.text(name)),
            find.descendant(
              of: tile,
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

    testWidgets('with nine categories the lone last tile keeps its column '
        'width and the shared height', (tester) async {
      await addCategory(tester, 'mental_math', 'Mental Math', 9);
      await onPractice(tester, () async {
        expect(categoryTiles, findsNWidgets(9));
        final rects = [
          for (var i = 0; i < 9; i++) tester.getRect(categoryTiles.at(i)),
        ];
        expect(rects[8].left, rects[0].left);
        expect(rects[8].width, rects[0].width);
        for (final rect in rects) {
          expect(rect.height, rects[0].height);
        }
        expect(rects[8].top, greaterThan(rects[7].bottom), reason: 'own row');
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('at text scale 2.0 every tile grows to one shared height', (
      tester,
    ) async {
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
      await tester.scrollUntilVisible(find.text('Estimation'), 200);
      await tester.pumpAndSettle();

      final heights = {
        for (final tile in find.byType(PracticeTile).evaluate())
          tester.getSize(find.byWidget(tile.widget)).height,
      };
      expect(find.byType(PracticeTile), findsAtLeastNWidgets(8));
      expect(heights, hasLength(1), reason: 'one shared height: $heights');
      expect(heights.single, greaterThan(AppSizes.practiceTileHeight));
      expect(tester.takeException(), isNull, reason: 'no overflow');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    });
  });

  group('Multiple categories', () {
    testWidgets('Multiple categories opens custom mode from its left icon and '
        'its chevron', (tester) async {
      await onPractice(tester, () async {
        final before = await sessions(tester);
        for (final icon in [Icons.tune, Icons.chevron_right]) {
          final target = find.descendant(
            of: multipleTile,
            matching: find.byIcon(icon),
          );
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(
            find.byType(SessionSetupScreen),
            findsOneWidget,
            reason: '$icon',
          );
          expect(appRouter.state.uri.queryParameters, {
            SessionSetupParams.mode: 'custom',
          }, reason: '$icon');
          expect(await sessions(tester), before, reason: '$icon');

          await tester.tap(find.byType(SetupBackButton));
          await tester.pumpAndSettle();
          expect(find.byType(PracticeScreen), findsOneWidget);
        }
      });
    });

    testWidgets('with eight categories every tile, Multiple categories '
        'included, has one height', (tester) async {
      await onPractice(tester, () async {
        final tiles = find.byType(PracticeTile);
        expect(tiles, findsNWidgets(9));
        final heights = [
          for (var i = 0; i < 9; i++) tester.getSize(tiles.at(i)).height,
        ];
        expect(
          heights.reduce(max) - heights.reduce(min),
          0,
          reason: '$heights',
        );
        final multiple = tester.getRect(multipleTile);
        expect(multiple.left, tester.getRect(categoryTiles.at(0)).left);
        expect(multiple.right, tester.getRect(categoryTiles.at(1)).right);
      });
    });

    testWidgets('while the categories load, the section keeps its shape and '
        'Multiple categories still works', (tester) async {
      await onPractice(
        tester,
        () async {
          expect(categoryTiles, findsNothing);
          expect(find.byType(CircularProgressIndicator), findsNothing);
          final label = tester.getRect(find.text('PICK CATEGORIES'));
          final or = tester.getRect(find.text('or'));
          final multiple = tester.getRect(find.text('Multiple categories'));
          expect(or.top, greaterThan(label.bottom));
          expect(multiple.top, greaterThan(or.bottom));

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
        strip('All categories'),
        strip('Weak spots'),
        categoryTile('Percentages'),
        multipleTile,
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
