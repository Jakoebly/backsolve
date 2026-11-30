import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/answer_row.dart';
import 'package:backsolve/presentation/widgets/keypad.dart';
import 'package:backsolve/presentation/widgets/primary_button.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/question_screen_harness.dart';

/// The typing rules through the keypad (FR-012, FR-014, SC-007), the dimmed
/// keypad during feedback (FR-017), and double taps (spec edge case).
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await Seeder(db, now: () => DateTime(2026, 9, 16, 15, 30)).seedIfEmpty();
  });

  tearDown(() => db.close());

  final config = SessionConfig(
    type: SessionType.fixedSet,
    difficulty: const FixedDifficultySetting(DifficultyLevel.l2),
    answerMode: AnswerMode.exact,
    categoryIds: const ['growth_cagr'],
    presetKind: PresetKind.category,
  );

  Future<QuestionScreenHarness> open(WidgetTester tester) =>
      QuestionScreenHarness.open(tester, db: db, config: config);

  /// The answer row's text as drawn (thousands grouped), without the
  /// caret's placeholder character.
  String shown(WidgetTester tester) => tester
      .widget<RichText>(
        find
            .descendant(
              of: find.byType(AnswerRow),
              matching: find.byType(RichText),
            )
            .first,
      )
      .text
      .toPlainText()
      .replaceAll('￼', '');

  testWidgets('the keypad has the twelve keys of FR-012', (tester) async {
    final h = await open(tester);
    for (final label in [
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      '.',
      '0',
    ]) {
      expect(
        find.descendant(of: find.byType(Keypad), matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.bySemanticsLabel('Backspace'), findsOneWidget);
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
    await h.close();
  });

  testWidgets('"." first types "0."', (tester) async {
    final h = await open(tester);
    await h.tapKey('.');
    expect(h.answerRow, const AnswerRowState.typing('0.'));
    expect(h.primaryButton.onPressed, isNotNull);
    await h.type('5');
    expect(h.answerRow, const AnswerRowState.typing('0.5'));
    await h.close();
  });

  testWidgets('a leading zero is replaced, never extended', (tester) async {
    final h = await open(tester);
    await h.type('00');
    expect(h.answerRow, const AnswerRowState.typing('0'));
    await h.type('5');
    expect(h.answerRow, const AnswerRowState.typing('5'));
    await h.close();
  });

  testWidgets('the 7th digit is ignored; thousands are grouped as typed', (
    tester,
  ) async {
    final h = await open(tester);
    await h.type('1234567');
    expect(h.answerRow, const AnswerRowState.typing('123456'));
    expect(shown(tester), contains('123,456'));
    await h.type('.');
    expect(shown(tester), contains('123,456.'));
    await h.type('7');
    expect(h.answerRow, const AnswerRowState.typing('123456.'));
    await h.close();
  });

  testWidgets('a second point is ignored', (tester) async {
    final h = await open(tester);
    await h.type('3.1.4');
    expect(h.answerRow, const AnswerRowState.typing('3.14'));
    await h.close();
  });

  testWidgets('backspace to empty brings back the placeholder and disables '
      'Submit', (tester) async {
    final h = await open(tester);
    await h.type('42');
    await h.tapKey('<');
    expect(h.answerRow, const AnswerRowState.typing('4'));
    await h.tapKey('<');
    expect(h.answerRow, const AnswerRowState.empty());
    expect(find.text('Type your answer here'), findsOneWidget);
    expect(h.primaryButton.onPressed, isNull);
    await h.tapKey('<');
    expect(h.answerRow, const AnswerRowState.empty(), reason: 'no-op');
    await h.close();
  });

  testWidgets('during feedback the keypad is dimmed and ignores taps', (
    tester,
  ) async {
    final h = await open(tester);
    final typed = h.rightAnswer;
    await h.answer(correct: true);
    final keypad = find.byType(Keypad);
    expect(tester.widget<Keypad>(keypad).enabled, isFalse);
    expect(
      tester
          .widget<Opacity>(
            find.descendant(of: keypad, matching: find.byType(Opacity)),
          )
          .opacity,
      AppOpacity.disabled,
    );
    await tester.tap(
      find.descendant(of: keypad, matching: find.text('7')),
      warnIfMissed: false,
    );
    await tester.tap(find.bySemanticsLabel('Backspace'), warnIfMissed: false);
    await tester.pump();
    expect(h.answerRow, AnswerRowState.correct(typed));
    expect(h.session.entry.text, typed);

    await h.tapPrimary();
    expect(tester.widget<Keypad>(keypad).enabled, isTrue);
    expect(
      tester
          .widget<Opacity>(
            find.descendant(of: keypad, matching: find.byType(Opacity)),
          )
          .opacity,
      1,
    );
    await h.close();
  });

  testWidgets('a double tap on Submit judges once', (tester) async {
    final h = await open(tester);
    await h.type(h.wrongAnswer);
    final submit = find.byType(PrimaryButton);
    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(h.session.answeredCount, 1);
    expect(h.feedback.verdicts, ['incorrect(haptics: true)']);
    expect(h.primaryButton.label, 'Next question');
    await h.close();
  });

  testWidgets('a double tap on Next question skips nothing', (tester) async {
    final h = await open(tester);
    await h.answer(correct: true);
    final next = find.byType(PrimaryButton);
    await tester.tap(next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(h.session.questionNumber, 2);
    expect(h.session.phase, SessionPhase.answering);
    expect(h.session.answeredCount, 1, reason: 'nothing judged');
    expect(find.text('2 of 20'), findsOneWidget);
    await h.close();
  });
}
