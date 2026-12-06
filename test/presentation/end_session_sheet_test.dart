import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/screens/home/home_screen.dart';
import 'package:backsolve/presentation/screens/session/question_screen.dart';
import 'package:backsolve/presentation/screens/session/session_end_screen.dart';
import 'package:backsolve/presentation/widgets/answer_row.dart';
import 'package:backsolve/presentation/widgets/primary_button.dart';
import 'package:backsolve/presentation/widgets/question_card.dart';
import 'package:backsolve/presentation/widgets/secondary_button.dart';
import 'package:backsolve/presentation/widgets/session_progress_card.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/question_screen_harness.dart';

/// Leaving a session mid-way (US5 scenarios 1–4, FR-033, FR-034, SC-009):
/// in every session type and screen state, the back chevron and the system
/// back open "End this session?"; every way of dismissing it restores the
/// screen exactly. "End session" cancels a fixed or timed session back to
/// the screen it was opened from (Home here), and finishes an open one,
/// which shows the placeholder (user request, 2026-12-01).
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => DateTime(2026, 9, 16, 15, 30)).seedIfEmpty();
  });

  tearDown(() => db.close());

  SessionConfig config(SessionType type) => SessionConfig(
    type: type,
    difficulty: const AdaptiveDifficultySetting(DifficultyLevel.l2),
    answerMode: AnswerMode.exact,
    categoryIds: const ['percentages'],
    presetKind: PresetKind.category,
  );

  /// Everything the screen shows: progress, question, answer row and button.
  Object visible(WidgetTester tester) => (
    tester.widget<SessionProgressCard>(find.byType(SessionProgressCard)).data,
    tester.widget<QuestionCard>(find.byType(QuestionCard)).levelLabel,
    tester.widget<QuestionCard>(find.byType(QuestionCard)).text,
    tester.widget<AnswerRow>(find.byType(AnswerRow)).state,
    tester.widget<PrimaryButton>(find.byType(PrimaryButton)).label,
    tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed != null,
  );

  /// The sheet's line: fixed and timed sessions are cancelled, an open
  /// session finishes.
  String line(SessionType type) => type == SessionType.open
      ? 'This finishes your open session.'
      : "Leaving now discards this session's progress.";

  void expectSheet(QuestionScreenHarness h) {
    expect(find.text('End this session?'), findsOneWidget);
    expect(find.text(line(h.config.type)), findsOneWidget);
    expect(
      find.widgetWithText(PrimaryButton, 'Keep practicing'),
      findsOneWidget,
    );
    expect(find.widgetWithText(SecondaryButton, 'End session'), findsOneWidget);
    expect(h.paused, isTrue, reason: 'the clock stops under the sheet');
  }

  /// One state of the screen the sheet is opened from (US5 scenario 1).
  final states = <String, Future<void> Function(QuestionScreenHarness)>{
    'empty': (h) async {},
    'typing': (h) => h.type('12.5'),
    'feedback': (h) => h.answer(correct: false),
  };

  for (final type in SessionType.values) {
    for (final MapEntry(key: state, value: reach) in states.entries) {
      final ending = type == SessionType.open
          ? 'finishes it'
          : 'goes back without the placeholder';
      testWidgets('${type.name}, $state: the chevron and the system back open '
          'the sheet; Keep practicing, a drag down and a tap outside each '
          'restore the screen exactly; End session $ending', (tester) async {
        final h = await QuestionScreenHarness.open(
          tester,
          db: db,
          config: config(type),
        );
        // One answered question first, so the counters are not all zero.
        await h.answer(correct: true);
        await h.tapPrimary();
        await h.elapse(const Duration(seconds: 3));
        await reach(h);

        final session = h.session;
        final remaining = h.remaining;
        final screen = visible(tester);
        final verdicts = [...h.feedback.verdicts];

        void expectRestored(String how) {
          expect(find.text('End this session?'), findsNothing, reason: how);
          expect(find.byType(QuestionScreen), findsOneWidget, reason: how);
          expect(h.paused, isFalse, reason: how);
          expect(identical(h.session, session), isTrue, reason: how);
          expect(h.remaining, remaining, reason: how);
          expect(visible(tester), screen, reason: how);
        }

        // The chevron, then Keep practicing.
        await h.tapBack();
        expectSheet(h);
        await h.elapse(const Duration(seconds: 20));
        await tester.tap(find.text('Keep practicing'));
        await tester.pumpAndSettle();
        expectRestored('Keep practicing');

        // The system back, then a drag down.
        await h.systemBack();
        expectSheet(h);
        await h.elapse(const Duration(seconds: 20));
        await tester.drag(find.text('End this session?'), const Offset(0, 400));
        await tester.pumpAndSettle();
        expectRestored('drag down');

        // The chevron, then a tap on the dimmed screen above the sheet.
        await h.tapBack();
        expectSheet(h);
        await tester.tapAt(const Offset(180, 40));
        await tester.pumpAndSettle();
        expectRestored('tap outside');

        // The system back while the sheet is open closes the sheet only.
        await h.systemBack();
        expectSheet(h);
        await h.systemBack();
        expectRestored('system back on the sheet');

        // The system back, then End session.
        await h.systemBack();
        expectSheet(h);
        await tester.tap(find.text('End session'));
        await tester.pumpAndSettle();
        expect(find.byType(QuestionScreen), findsNothing);
        if (type == SessionType.open) {
          expect(find.byType(SessionEndScreen), findsOneWidget);
        } else {
          expect(find.byType(SessionEndScreen), findsNothing);
          expect(
            find.byType(HomeScreen),
            findsOneWidget,
            reason: 'opened there',
          );
        }
        expect(h.feedback.verdicts, verdicts, reason: 'nothing judged');
        await h.close();
      });
    }
  }

  testWidgets('a second back while the sheet opens is ignored: one sheet', (
    tester,
  ) async {
    final h = await QuestionScreenHarness.open(
      tester,
      db: db,
      config: config(SessionType.fixedSet),
    );
    final back = find.bySemanticsLabel('Back');
    await tester.tap(back);
    await tester.tap(back, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('End this session?'), findsOneWidget);

    await tester.tap(find.text('Keep practicing'));
    await tester.pumpAndSettle();
    expect(find.text('End this session?'), findsNothing);
    expect(h.paused, isFalse);
    await h.close();
  });
}
