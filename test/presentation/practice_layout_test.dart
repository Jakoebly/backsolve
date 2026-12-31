import 'dart:math';

import 'package:backsolve/app.dart';
import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/navigation/app_router.dart';
import 'package:backsolve/presentation/navigation/app_routes.dart';
import 'package:backsolve/presentation/providers/database_providers.dart';
import 'package:backsolve/presentation/providers/session_runtime_providers.dart';
import 'package:backsolve/presentation/screens/practice/practice_screen.dart';
import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/practice_category_card.dart';
import 'package:backsolve/presentation/widgets/practice_quick_start_card.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_monotonic_clock.dart';
import '../support/line_count.dart';
import '../support/real_fonts.dart';
import '../support/recording_answer_feedback.dart';

/// Practice's layout in real Roboto (the test font is far wider, so names
/// would wrap where no device wraps them): the fit without scrolling on a
/// Galaxy S23 (360 × 780) and other phones, the stretch when it fits, the
/// scroll when it cannot, and the rows growing with large text.
///
/// The frame is the shell on the seeded in-memory database, switched to
/// Practice, at 1 px per dp, with the mockups' status bar (36 dp) and
/// gesture bar (21 dp) as view padding. Skipped without the real fonts.
void main() {
  late bool fontsLoaded;
  late AppDatabase db;
  final now = DateTime(2026, 9, 16, 15, 30);

  setUpAll(() async {
    fontsLoaded = await loadRealFonts();
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => now).seedIfEmpty();
  });

  tearDown(() => db.close());

  /// Pumps the app at [size] (dp, at 1 px per dp) with the 36 / 21 dp
  /// insets, after adding [extraCategories] after the seeded ones, switches
  /// to Practice, runs [body] with the layout probes, then disposes the
  /// tree like `practice_screen_test.dart` does. [textScale] scales every
  /// text. Returns without running [body] (marking the test skipped) when
  /// the real fonts are missing.
  Future<void> pumpPractice(
    WidgetTester tester,
    Size size,
    Future<void> Function(PracticeLayout layout) body, {
    double textScale = 1,
    List<String> extraCategories = const [],
  }) async {
    if (!fontsLoaded) {
      markTestSkipped('Roboto not found in the Flutter SDK cache');
      return;
    }
    const insets = FakeViewPadding(top: 36, bottom: 21);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1
      ..padding = insets
      ..viewPadding = insets;
    addTearDown(tester.view.reset);
    if (textScale != 1) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    for (final (index, name) in extraCategories.indexed) {
      await tester.runAsync(
        () => db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                id: 'extra_$index',
                name: name,
                displayOrder: 9 + index,
                level: 1,
                accuracy: 50,
                avgAnswerSeconds: 5,
                levelHistory: const [],
              ),
            ),
      );
    }

    final layout = PracticeLayout(tester);
    await tester.pumpWidget(
      // Above everything, so it hears Practice's overscroll.
      NotificationListener<OverscrollNotification>(
        onNotification: (notification) {
          layout.overscrolls.add(notification.overscroll);
          return false;
        },
        child: ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            clockProvider.overrideWithValue(() => now),
            randomProvider.overrideWithValue(Random(42)),
            monotonicClockProvider.overrideWithValue(FakeMonotonicClock().now),
            answerFeedbackProvider.overrideWithValue(RecordingAnswerFeedback()),
          ],
          child: const BacksolveApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
    try {
      await body(layout);
    } finally {
      appRouter.go(AppRoutes.homePath);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      // A duration is needed: a plain pump() only flushes microtasks and
      // would leave drift's zero-duration cleanup timers queued.
      await tester.pump(const Duration(milliseconds: 1));
    }
  }

  /// The phone sizes that fit at the default text size, the S23 included.
  const fitting = [
    (Size(360, 780), 'Galaxy S23'),
    (Size(360, 800), 'mockup frame'),
    (Size(412, 892), 'large phone'),
  ];

  /// A quick start card at the default text size: `sm` padding around the
  /// header row and the pill, `sm` apart: 12 + 50 + 12 + 34 + 12 = 120 dp.
  const quickStartHeight =
      AppSpacing.sm * 3 +
      AppSizes.quickStartHeaderHeight +
      AppSizes.quickStartPillHeight;

  /// A small tolerance for laid-out positions.
  const epsilon = 0.01;

  testWidgets('at 360 × 780 every category name and summary takes one line', (
    tester,
  ) async {
    await pumpPractice(tester, const Size(360, 780), (layout) async {
      for (final name in [
        ...PracticeLayout.seededNames,
        PracticeCategoryRow.multipleCategoriesLabel,
      ]) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: layout.rowFinder, matching: find.text(name)),
        );
        expect(lineCount(paragraph), 1, reason: name);
      }
      for (final text in ['All categories', 'Weakest categories']) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
        expect(lineCount(paragraph), 1, reason: text);
      }
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('at 360 × 780, 360 × 800 and 412 × 892 the screen fits without '
      'scrolling and the categories card fills it down to the bar', (
    tester,
  ) async {
    for (final (size, name) in fitting) {
      await pumpPractice(tester, size, (layout) async {
        final where = '$name $size';
        expect(layout.position.maxScrollExtent, 0, reason: where);
        expect(
          layout.categoryCard.bottom,
          moreOrLessEquals(
            layout.bar.top - AppSizes.practiceCardGap,
            epsilon: epsilon,
          ),
          reason: where,
        );
        expect(layout.multipleFinder.hitTestable(), findsOneWidget);
        // The rows share the spare height equally.
        final rows = layout.rows;
        expect(rows, hasLength(7), reason: where);
        expect(rows.first.height, greaterThan(AppSizes.categoryRowHeight));
        for (final row in rows) {
          expect(
            row.height,
            moreOrLessEquals(rows.first.height, epsilon: epsilon),
            reason: where,
          );
        }
        for (final card in layout.cards) {
          expect(card.height, quickStartHeight, reason: where);
        }
        expect(tester.takeException(), isNull, reason: where);
      });
    }
  });

  testWidgets('a drag stretches and springs back without scrolling at every '
      'size that fits', (tester) async {
    for (final (size, name) in fitting) {
      await pumpPractice(tester, size, (layout) async {
        final where = '$name $size';
        final title = layout.title;
        final card = layout.categoryCard;
        expect(
          find.descendant(
            of: find.byType(PracticeScreen),
            matching: find.byType(StretchingOverscrollIndicator),
          ),
          findsOneWidget,
          reason: where,
        );

        await tester.drag(layout.scrollableFinder, const Offset(0, -120));
        await tester.pumpAndSettle();
        await tester.drag(layout.scrollableFinder, const Offset(0, 120));
        await tester.pumpAndSettle();

        expect(
          layout.overscrolls.where((o) => o > 0),
          isNotEmpty,
          reason: '$where: overscroll at the end',
        );
        expect(
          layout.overscrolls.where((o) => o < 0),
          isNotEmpty,
          reason: '$where: overscroll at the start',
        );
        expect(layout.position.pixels, 0, reason: where);
        expect(layout.title, title, reason: where);
        expect(layout.categoryCard, card, reason: where);
      });
    }
  });

  testWidgets('with eight categories at 360 × 780 the screen scrolls and the '
      'card clears the bar', (tester) async {
    await pumpPractice(tester, const Size(360, 780), (layout) async {
      expect(layout.position.maxScrollExtent, greaterThan(0));
      layout.position.jumpTo(layout.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(layout.multipleFinder.hitTestable(), findsOneWidget);
      expect(
        layout.categoryCard.bottom,
        moreOrLessEquals(
          layout.bar.top - AppSizes.practiceCardGap,
          epsilon: epsilon,
        ),
      );
      expect(layout.rows, hasLength(9));
      for (final row in layout.rows) {
        expect(
          row.height,
          moreOrLessEquals(AppSizes.categoryRowHeight, epsilon: epsilon),
        );
      }
      expect(tester.takeException(), isNull);
    }, extraCategories: const ['Mental Math', 'Market Sizing']);
  });

  testWidgets('at text scale 2.0 on 360 × 780 the rows grow, nothing clips, '
      'and the screen scrolls', (tester) async {
    await pumpPractice(tester, const Size(360, 780), (layout) async {
      expect(layout.position.maxScrollExtent, greaterThan(0));
      expect(tester.takeException(), isNull);

      for (final parent in [layout.cardFinder, layout.rowFinder]) {
        for (final element
            in find
                .descendant(of: parent, matching: find.byType(RichText))
                .evaluate()) {
          final paragraph = element.renderObject! as RenderParagraph;
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: paragraph.text.toPlainText(),
          );
        }
      }
      for (final row in layout.rows) {
        expect(row.height, greaterThan(AppSizes.categoryRowHeight));
      }

      const safeTop = 36.0;
      final items = [
        for (var i = 0; i < 2; i++) layout.cardFinder.at(i),
        for (var i = 0; i < layout.rows.length; i++) layout.rowFinder.at(i),
      ];
      for (final (index, item) in items.indexed) {
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        final rect = tester.getRect(item);
        expect(
          rect.top,
          greaterThanOrEqualTo(safeTop - epsilon),
          reason: '$index',
        );
        expect(
          rect.bottom,
          lessThanOrEqualTo(
            layout.bar.top - AppSizes.practiceCardGap + epsilon,
          ),
          reason: '$index',
        );
      }

      layout.position.jumpTo(layout.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        layout.categoryCard.bottom,
        moreOrLessEquals(
          layout.bar.top - AppSizes.practiceCardGap,
          epsilon: epsilon,
        ),
      );
      expect(tester.takeException(), isNull);
    }, textScale: 2.0);
  });

  testWidgets('in landscape or split screen (800 × 360) the screen scrolls '
      'and Multiple categories is reachable clear of the bar', (tester) async {
    await pumpPractice(tester, const Size(800, 360), (layout) async {
      expect(layout.position.maxScrollExtent, greaterThan(0));
      expect(tester.takeException(), isNull);
      layout.position.jumpTo(layout.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(layout.multipleFinder.hitTestable(), findsOneWidget);
      expect(
        layout.categoryCard.bottom,
        lessThanOrEqualTo(layout.bar.top - AppSizes.practiceCardGap + epsilon),
      );
      expect(tester.takeException(), isNull);
    });
  });
}

/// Live probes into the pumped Practice screen. Every getter reads the
/// current layout, so it stays right after a scroll.
class PracticeLayout {
  PracticeLayout(this.tester);

  final WidgetTester tester;

  /// The `overscroll` of every [OverscrollNotification] heard so far.
  final overscrolls = <double>[];

  /// The seeded category names, in display order.
  static const seededNames = [
    'Percentages',
    'Multiplication',
    'Division & Ratios',
    'Growth & CAGR',
    'Margins & Breakeven',
    'Big Numbers',
  ];

  /// The "Practice" title (the tab label shares the text, not the style).
  Finder get titleFinder => find.byWidgetPredicate(
    (widget) =>
        widget is Text &&
        widget.data == 'Practice' &&
        widget.style == AppTextStyles.screenTitle,
  );

  Rect get title => tester.getRect(titleFinder);

  /// Every row of the categories card, Multiple categories last.
  Finder get rowFinder => find.byType(PracticeCategoryRow);

  List<Rect> get rows => [
    for (var i = 0; i < rowFinder.evaluate().length; i++)
      tester.getRect(rowFinder.at(i)),
  ];

  /// The Multiple categories row.
  Finder get multipleFinder => find.byWidgetPredicate(
    (widget) => widget is PracticeCategoryRow && widget.accent,
  );

  /// The categories card.
  Rect get categoryCard => tester.getRect(find.byType(PracticeCategoryCard));

  Finder get cardFinder => find.byType(PracticeQuickStartCard);

  List<Rect> get cards => [
    tester.getRect(cardFinder.at(0)),
    tester.getRect(cardFinder.at(1)),
  ];

  /// The floating bottom bar: the white, bordered, `lg`-rounded container.
  Finder get barFinder => find.byWidgetPredicate((widget) {
    if (widget is! Container) return false;
    final decoration = widget.decoration;
    return decoration is BoxDecoration &&
        decoration.color == AppColors.surface &&
        decoration.borderRadius == AppRadius.lgAll &&
        decoration.border != null;
  });

  Rect get bar => tester.getRect(barFinder);

  /// Practice's own scroll view.
  Finder get scrollableFinder => find
      .descendant(
        of: find.byType(PracticeScreen),
        matching: find.byType(Scrollable),
      )
      .first;

  ScrollPosition get position =>
      tester.state<ScrollableState>(scrollableFinder).position;
}
