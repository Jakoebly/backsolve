import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/navigation/app_router.dart';
import 'package:backsolve/presentation/providers/live_session_controller.dart';
import 'package:backsolve/presentation/screens/home/home_screen.dart';
import 'package:backsolve/presentation/screens/session/question_screen.dart';
import 'package:backsolve/presentation/screens/session/session_end_screen.dart';
import 'package:backsolve/presentation/screens/shell/app_shell.dart';
import 'package:backsolve/presentation/widgets/primary_button.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/question_screen_harness.dart';

/// The session end placeholder (FR-036, research R-13), reached the way
/// every session end reaches it: the question screen's listener sees the
/// session end and goes there, replacing the stack.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => DateTime(2026, 9, 16, 15, 30)).seedIfEmpty();
  });

  tearDown(() => db.close());

  final config = SessionConfig(
    type: SessionType.open,
    difficulty: const AdaptiveDifficultySetting(DifficultyLevel.l2),
    answerMode: AnswerMode.exact,
    categoryIds: const ['margins_breakeven'],
    presetKind: PresetKind.category,
  );

  /// Opens a session, answers one question, then ends it (as "End session"
  /// will), which shows the placeholder.
  Future<QuestionScreenHarness> openPlaceholder(WidgetTester tester) async {
    final h = await QuestionScreenHarness.open(tester, db: db, config: config);
    await h.answer(correct: true);
    ProviderScope.containerOf(
      tester.element(find.byType(QuestionScreen)),
    ).read(liveSessionControllerProvider(config).notifier).end();
    await tester.pumpAndSettle();
    return h;
  }

  void expectHome(WidgetTester tester) {
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(AppShell), findsOneWidget, reason: 'with the nav bar');
    expect(appRouter.state.uri.path, '/', reason: 'the Home tab');
    expect(find.byType(SessionEndScreen), findsNothing);
    expect(find.byType(QuestionScreen), findsNothing);
  }

  testWidgets('shows the exact copy, no numbers and a single button', (
    tester,
  ) async {
    final h = await openPlaceholder(tester);
    expect(find.byType(SessionEndScreen), findsOneWidget);
    expect(find.byType(QuestionScreen), findsNothing);
    expect(find.text('Session complete.'), findsOneWidget);
    expect(
      find.text('A result overview will come in a later version.'),
      findsOneWidget,
    );
    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, 'Back to Home'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d')), findsNothing, reason: 'FR-036');
    expect(find.byType(AppShell), findsNothing, reason: 'no nav bar here');
    await h.close();
  });

  testWidgets('Back to Home opens Home with the nav bar and Home selected', (
    tester,
  ) async {
    final h = await openPlaceholder(tester);
    await tester.tap(find.text('Back to Home'));
    await tester.pumpAndSettle();
    expectHome(tester);
    await h.close();
  });

  testWidgets('system back on the placeholder goes Home too', (tester) async {
    final h = await openPlaceholder(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expectHome(tester);
    await h.close();
  });

  testWidgets('back from Home reaches neither the placeholder nor the '
      'question screen', (tester) async {
    final h = await openPlaceholder(tester);
    await tester.tap(find.text('Back to Home'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SessionEndScreen), findsNothing);
    expect(find.byType(QuestionScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    await h.close();
  });
}
