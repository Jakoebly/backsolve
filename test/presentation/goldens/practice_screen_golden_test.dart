import 'dart:math';

import 'package:backsolve/app.dart';
import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/navigation/app_router.dart';
import 'package:backsolve/presentation/navigation/app_routes.dart';
import 'package:backsolve/presentation/providers/database_providers.dart';
import 'package:backsolve/presentation/providers/session_runtime_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_monotonic_clock.dart';
import '../../support/real_fonts.dart';
import '../../support/recording_answer_feedback.dart';

/// Practice's golden, in the same frame as `home_screen_golden_test.dart`:
/// `BacksolveApp` on the seeded in-memory database at the fixed clock
/// 2026-09-16 15:30 with the default presets, switched to the Practice
/// tab, 360 × 800 dp at 1.2 px per dp (432 × 960 px) with the 36 / 21 dp
/// status and gesture bars, in real Roboto and Material icons (skipped
/// without them). The root [View] is captured.
///
/// Reviewed beside `docs/mockups_screens/practice_list.png` scaled × 0.72
/// (1.2 / 1.675 px per dp). The known differences from the mockup:
/// - on request the layout is spaced out vertically (cards 120 dp instead
///   of 113, gaps 12 instead of 9, title gap 16), Fractions to % and
///   Estimation are gone, and the remaining rows grow so the categories
///   card reaches down to the bottom bar;
/// - the screen keeps the app's 20 dp side padding (mockup 18) and the
///   shell's bottom bar;
/// - Roboto stands in for the mockup's Segoe UI, and the "QUICK START" and
///   "CATEGORIES" labels keep the app's section label style.
///
/// Regenerate with `flutter test --update-goldens` on this file only, and
/// review the image beside the mockup before committing.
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

  testWidgets('Practice matches practice.png', (tester) async {
    if (!fontsLoaded) {
      markTestSkipped('Roboto not found in the Flutter SDK cache');
      return;
    }
    const pxPerDp = 1.2;
    const insets = FakeViewPadding(top: 36 * pxPerDp, bottom: 21 * pxPerDp);
    tester.view
      ..physicalSize = const Size(360 * pxPerDp, 800 * pxPerDp)
      ..devicePixelRatio = pxPerDp
      ..padding = insets
      ..viewPadding = insets;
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
    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();

    await expectLater(find.byType(View), matchesGoldenFile('practice.png'));

    // Back to Home for the shared router, then dispose inside the test so
    // drift's stream-cleanup timer fires before tearDown closes the
    // database.
    appRouter.go(AppRoutes.homePath);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
