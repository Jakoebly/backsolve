import 'dart:math';

import 'package:backsolve/app.dart';
import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/providers/database_providers.dart';
import 'package:backsolve/presentation/providers/session_runtime_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_monotonic_clock.dart';
import '../../support/real_fonts.dart';
import '../../support/recording_answer_feedback.dart';

/// Home's golden (feature 004 contracts/presentation.md §6, research R-10).
///
/// The frame is the mockups' own: `BacksolveApp` on the seeded in-memory
/// database at the fixed clock 2026-09-16 15:30, 360 × 800 dp at 1.2 px
/// per dp (432 × 960 px), with the status bar (36 dp) and gesture bar
/// (21 dp) as view padding, in real Roboto and Material icons (skipped
/// without them). The root [View] is captured, so the image is in physical
/// pixels.
///
/// `home.png` was captured **before** feature 004 touched anything, from
/// the unchanged Home. It proves the Practice redesign leaves Home alone
/// (SC-006): it must never be regenerated in this feature. If it fails,
/// Home changed, and that is a bug to fix in code.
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

  testWidgets('Home matches home.png', (tester) async {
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

    await expectLater(find.byType(View), matchesGoldenFile('home.png'));

    // Dispose inside the test so drift's stream-cleanup timer fires in the
    // test zone, before tearDown closes the database.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
