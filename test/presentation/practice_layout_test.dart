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
import 'package:backsolve/presentation/widgets/practice_quick_start_card.dart';
import 'package:backsolve/presentation/widgets/practice_tile.dart';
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
/// would wrap where no device wraps them): the fit on a Galaxy S23
/// (360 × 780) and other phones, the stretch when it fits, the scroll when
/// it cannot, and the wrapping of the category names.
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

  testWidgets("at 360 × 780 'Margins & Breakeven' wraps to two lines and "
      'the other names stay on one', (tester) async {
    await pumpPractice(tester, const Size(360, 780), (layout) async {
      for (final name in PracticeLayout.seededNames) {
        final text = find.descendant(
          of: layout.categoryTile(name),
          matching: find.text(name),
        );
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(
          lineCount(paragraph),
          name == 'Margins & Breakeven' ? 2 : 1,
          reason: name,
        );
        final tile = tester.getRect(layout.categoryTile(name));
        final textRect = tester.getRect(text);
        expect(tile.contains(textRect.topLeft), isTrue, reason: name);
        expect(
          tile.contains(textRect.bottomRight - const Offset(0.01, 0.01)),
          isTrue,
          reason: name,
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: name);
      }
      expect(tester.takeException(), isNull);
    });
  });

  /// The phone sizes that fit at the default text size. The S23
  /// (360 × 780) scrolls a little since the quick start cards grew to
  /// 102 dp (user request); it has its own case below.
  const fitting = [
    (Size(360, 800), 'mockup frame'),
    (Size(412, 892), 'large phone'),
  ];

  /// A small tolerance for laid-out positions.
  const epsilon = 0.01;

  testWidgets('fits at 360 × 800 and 412 × 892 at the default text size', (
    tester,
  ) async {
    for (final (size, name) in fitting) {
      await pumpPractice(tester, size, (layout) async {
        final where = '$name $size, spare ${layout.spare} dp';
        // ignore: avoid_print
        print('Practice spare height at $size: ${layout.spare} dp');
        expect(layout.position.maxScrollExtent, 0, reason: where);
        expect(
          layout.multiple.bottom,
          lessThanOrEqualTo(layout.bar.top - AppSpacing.sm),
          reason: where,
        );
        for (final tile in layout.tiles) {
          expect(tile.height, AppSizes.practiceTileHeight, reason: where);
        }
        for (final card in layout.cards) {
          expect(
            card.height,
            AppSizes.quickStartHeaderHeight + AppSizes.quickStartFooterHeight,
            reason: where,
          );
        }
        expect(tester.takeException(), isNull, reason: where);
      });
    }
  });

  testWidgets('a drag stretches and springs back without scrolling at both '
      'sizes that fit', (tester) async {
    for (final (size, name) in fitting) {
      await pumpPractice(tester, size, (layout) async {
        final where = '$name $size';
        final title = layout.title;
        final multiple = layout.multiple;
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
        expect(layout.multiple, multiple, reason: where);
      });
    }
  });

  testWidgets('on the S23 (360 × 780) the screen scrolls by 13 dp and the '
      'last tile clears the bar', (tester) async {
    await pumpPractice(tester, const Size(360, 780), (layout) async {
      final extent = layout.position.maxScrollExtent;
      // ignore: avoid_print
      print('Practice scroll extent at 360 × 780: $extent dp');
      expect(extent, moreOrLessEquals(13, epsilon: epsilon));
      for (final tile in layout.tiles) {
        expect(tile.height, AppSizes.practiceTileHeight);
      }
      for (final card in layout.cards) {
        expect(
          card.height,
          AppSizes.quickStartHeaderHeight + AppSizes.quickStartFooterHeight,
        );
      }

      layout.position.jumpTo(extent);
      await tester.pumpAndSettle();
      expect(layout.multipleFinder.hitTestable(), findsOneWidget);
      expect(
        layout.multiple.bottom,
        moreOrLessEquals(layout.bar.top - AppSpacing.sm, epsilon: epsilon),
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('on 412 × 892 the content stays anchored at the top and the '
      'spare height is below it', (tester) async {
    late double phoneTop;
    await pumpPractice(tester, const Size(360, 800), (layout) async {
      phoneTop = layout.title.top;
    });
    await pumpPractice(tester, const Size(412, 892), (layout) async {
      expect(layout.title.top, phoneTop);
      expect(
        layout.bar.top - layout.multiple.bottom,
        greaterThan(AppSpacing.sm),
      );
    });
  });

  testWidgets('with ten categories at 360 × 780 the screen scrolls and the '
      'last tile clears the bar', (tester) async {
    await pumpPractice(tester, const Size(360, 780), (layout) async {
      expect(layout.position.maxScrollExtent, greaterThan(0));
      layout.position.jumpTo(layout.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(layout.multipleFinder.hitTestable(), findsOneWidget);
      expect(
        layout.multiple.bottom,
        moreOrLessEquals(layout.bar.top - AppSpacing.sm, epsilon: epsilon),
      );
      final heights = {for (final tile in layout.tiles) tile.height};
      expect(layout.tiles, hasLength(11));
      expect(heights, hasLength(1), reason: '$heights');
      expect(tester.takeException(), isNull);
    }, extraCategories: const ['Mental Math', 'Market Sizing']);
  });

  testWidgets('at text scale 2.0 on 360 × 780 everything wraps, nothing '
      'clips, and the screen scrolls', (tester) async {
    await pumpPractice(tester, const Size(360, 780), (layout) async {
      expect(layout.position.maxScrollExtent, greaterThan(0));
      expect(tester.takeException(), isNull);

      for (final parent in [layout.cardFinder, layout.tileFinder]) {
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

      final heights = {for (final tile in layout.tiles) tile.height};
      expect(heights, hasLength(1), reason: '$heights');
      expect(heights.single, greaterThan(AppSizes.practiceTileHeight));

      const safeTop = 36.0;
      final items = [
        for (var i = 0; i < 2; i++) layout.cardFinder.at(i),
        for (var i = 0; i < layout.tiles.length; i++) layout.tileFinder.at(i),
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
          lessThanOrEqualTo(layout.bar.top - AppSpacing.sm + epsilon),
          reason: '$index',
        );
      }

      layout.position.jumpTo(layout.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        layout.multiple.bottom,
        moreOrLessEquals(layout.bar.top - AppSpacing.sm, epsilon: epsilon),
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
        layout.multiple.bottom,
        lessThanOrEqualTo(layout.bar.top - AppSpacing.sm + epsilon),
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
    'Fractions to %',
    'Growth & CAGR',
    'Margins & Breakeven',
    'Big Numbers',
    'Estimation',
  ];

  /// The "Practice" title (the tab label shares the text, not the style).
  Finder get titleFinder => find.byWidgetPredicate(
    (widget) =>
        widget is Text &&
        widget.data == 'Practice' &&
        widget.style == AppTextStyles.screenTitle,
  );

  Rect get title => tester.getRect(titleFinder);

  /// Every tile, the Multiple categories tile last.
  Finder get tileFinder => find.byType(PracticeTile);

  List<Rect> get tiles => [
    for (var i = 0; i < tileFinder.evaluate().length; i++)
      tester.getRect(tileFinder.at(i)),
  ];

  Finder categoryTile(String name) => find.byWidgetPredicate(
    (widget) =>
        widget is PracticeTile &&
        widget.leadingIcon == null &&
        widget.label == name,
  );

  /// The full-width Multiple categories tile.
  Finder get multipleFinder => find.byWidgetPredicate(
    (widget) => widget is PracticeTile && widget.leadingIcon == Icons.tune,
  );

  Rect get multiple => tester.getRect(multipleFinder);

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

  /// The height left between the Multiple categories tile and the bar's
  /// `sm` clearance.
  double get spare => bar.top - AppSpacing.sm - multiple.bottom;
}
