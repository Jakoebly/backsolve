import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/screens/session/question_screen.dart';
import 'package:backsolve/presentation/screens/session/session_end_screen.dart';
import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/session_progress_card.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/question_screen_harness.dart';

/// An open session (US4 scenarios 1–5, FR-022): "Question n" and
/// "c correct" over a strip of the last ten outcomes, oldest on the left;
/// the session never ends by itself.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => DateTime(2026, 9, 16, 15, 30)).seedIfEmpty();
  });

  tearDown(() => db.close());

  final openSession = SessionConfig(
    type: SessionType.open,
    difficulty: const FixedDifficultySetting(DifficultyLevel.l1),
    answerMode: AnswerMode.exact,
    categoryIds: const ['margins_breakeven'],
    presetKind: PresetKind.category,
  );

  Future<QuestionScreenHarness> open(WidgetTester tester) =>
      QuestionScreenHarness.open(tester, db: db, config: openSession);

  Finder slices() => find.descendant(
    of: find.byType(OutcomeStrip),
    matching: find.byType(ColoredBox),
  );

  /// The strip's slice colours, left to right.
  List<Color> strip(WidgetTester tester) => [
    for (final box in tester.widgetList<ColoredBox>(slices())) box.color,
  ];

  /// The strip for [outcomes]: their colours, then empty slices up to ten.
  List<Color> expected(List<bool> outcomes) => [
    for (final o in outcomes) o ? AppColors.primary : AppColors.alert,
    for (var i = outcomes.length; i < 10; i++) AppColors.progressTrack,
  ];

  testWidgets('starts at "Question 1", "0 correct" and ten equal empty '
      'slices (US4 scenario 1)', (tester) async {
    final h = await open(tester);
    expect(find.text('Margins & Breakeven (Open)'), findsOneWidget);
    expect(find.text('Question 1'), findsOneWidget);
    expect(find.text('0 correct'), findsOneWidget);
    expect(strip(tester), expected(const []));
    final widths = {
      for (var i = 0; i < 10; i++) tester.getSize(slices().at(i)).width,
    };
    expect(widths, hasLength(1), reason: 'ten slices of one width');
    await h.close();
  });

  testWidgets('a slice appears on Submit, coloured by the verdict, while '
      '"Question n" waits for Next question (US4 scenarios 2–3)', (
    tester,
  ) async {
    final h = await open(tester);
    await h.answer(correct: true);
    expect(strip(tester), expected(const [true]));
    expect(find.text('1 correct'), findsOneWidget);
    expect(find.text('Question 1'), findsOneWidget, reason: 'not yet 2');

    await h.tapPrimary();
    expect(find.text('Question 2'), findsOneWidget);
    expect(strip(tester), expected(const [true]));

    await h.answer(correct: false);
    expect(strip(tester), expected(const [true, false]));
    expect(find.text('1 correct'), findsOneWidget, reason: 'wrong adds none');
    expect(find.text('Question 2'), findsOneWidget);
    await h.close();
  });

  testWidgets('after 12 answers the strip holds the last ten, oldest on the '
      'left (US4 scenario 4)', (tester) async {
    final h = await open(tester);
    const script = [
      true, false, true, true, false, false, //
      true, true, true, false, true, false,
    ];
    for (var k = 1; k <= script.length; k++) {
      await h.answer(correct: script[k - 1]);
      final shown = script.sublist(k > 10 ? k - 10 : 0, k);
      expect(strip(tester), expected(shown), reason: 'after answer $k');
      expect(
        find.text('${script.take(k).where((c) => c).length} correct'),
        findsOneWidget,
      );
      await h.tapPrimary();
    }
    expect(find.text('Question 13'), findsOneWidget);
    expect(strip(tester), expected(script.sublist(2)));
    await h.close();
  });

  testWidgets('30 answers never end the session (US4 scenario 5, FR-035)', (
    tester,
  ) async {
    final h = await open(tester);
    for (var n = 1; n <= 30; n++) {
      await h.answer(correct: n % 4 != 0);
      expect(h.primaryButton.label, 'Next question', reason: 'never Finish');
      await h.tapPrimary();
    }
    expect(find.byType(QuestionScreen), findsOneWidget);
    expect(find.byType(SessionEndScreen), findsNothing);
    expect(find.text('Question 31'), findsOneWidget);
    expect(find.text('23 correct'), findsOneWidget);
    expect(h.session.phase, SessionPhase.answering);
    await h.close();
  });
}
