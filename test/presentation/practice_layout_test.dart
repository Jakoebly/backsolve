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
                displayOrder: 100 + index,
                level: 1,
                accuracy: 50,
                avgAnswerSeconds: 5,
                levelHistory: const [],
              ),
            ),
      );
    }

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
    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
    try {
      await body(PracticeLayout(tester));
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
}

/// Live probes into the pumped Practice screen. Every getter reads the
/// current layout, so it stays right after a scroll.
class PracticeLayout {
  PracticeLayout(this.tester);

  final WidgetTester tester;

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
}
