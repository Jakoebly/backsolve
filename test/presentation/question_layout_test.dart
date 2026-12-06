import 'dart:math';

import 'package:backsolve/presentation/screens/session/question_view.dart';
import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/answer_row.dart';
import 'package:backsolve/presentation/widgets/keypad.dart';
import 'package:backsolve/presentation/widgets/session_progress_card.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// The question screen's layout budget (FR-012, plan.md "Constraints"):
/// no overflow on the reference phones or in landscape (where it scrolls),
/// keys at least 44 dp tall, and wide feedback that shrinks instead of
/// wrapping. `flutter test`'s font is much wider than Roboto, so these
/// limits hold with room to spare on a device.
void main() {
  /// The longest question text the 30 templates produce over 300 seeded
  /// draws each.
  final longestText = () {
    var longest = '';
    for (final category in categoryRegistry) {
      for (final template in category.templates) {
        final random = Random(7);
        for (var i = 0; i < 300; i++) {
          final text = template.generate(random).text;
          if (text.length > longest.length) longest = text;
        }
      }
    }
    return longest;
  }();

  QuestionViewData data(AnswerRowState answerRow, {String unit = 'units'}) =>
      QuestionViewData(
        titleName: 'Margins & Breakeven',
        typeLabel: '(Fixed)',
        progress: const FixedProgress(questionNumber: 20, answeredCount: 19),
        levelLabel: 'LEVEL 5',
        questionText: longestText,
        answerRow: answerRow,
        unit: unit,
        modeLabel: 'Estimation',
        keypadEnabled: true,
        primaryLabel: 'Next question',
        primaryEnabled: true,
      );

  Future<void> pumpAt(
    WidgetTester tester,
    Size size,
    QuestionViewData data,
  ) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: QuestionView(
          data: data,
          onBack: () {},
          onKey: (_) {},
          onPrimary: () {},
        ),
      ),
    );
    await tester.pump();
  }

  double maxScroll(WidgetTester tester) => tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .maxScrollExtent;

  test('the longest template text fits the 90-character budget', () {
    expect(longestText.length, inInclusiveRange(60, 90), reason: longestText);
  });

  for (final size in const [
    Size(360, 800),
    Size(360, 780),
    Size(412, 892),
    Size(320, 640),
    Size(800, 360),
  ]) {
    final name = '${size.width.toInt()} × ${size.height.toInt()}';

    testWidgets('$name: no overflow, every key at least 44 dp tall', (
      tester,
    ) async {
      await pumpAt(tester, size, data(const AnswerRowState.typing('123456.')));
      expect(tester.takeException(), isNull, reason: 'overflow at $name');
      final keys = find.descendant(
        of: find.byType(Keypad),
        matching: find.byType(InkWell),
      );
      expect(keys, findsNWidgets(12));
      for (final key in keys.evaluate()) {
        expect(
          tester.getSize(find.byElementPredicate((e) => e == key)).height,
          greaterThanOrEqualTo(AppSizes.keypadKeyMinHeight),
          reason: name,
        );
      }
    });
  }

  testWidgets('landscape scrolls to reach the button', (tester) async {
    await pumpAt(
      tester,
      const Size(800, 360),
      data(const AnswerRowState.empty()),
    );
    expect(maxScroll(tester), greaterThan(0));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Next question').hitTestable(), findsOneWidget);
  });

  testWidgets('incorrect "100,000 units" next to "99,999 units" shrinks onto '
      'one line instead of wrapping', (tester) async {
    await pumpAt(
      tester,
      const Size(360, 800),
      data(const AnswerRowState.incorrect(typed: '100000', expected: '99999')),
    );
    expect(tester.takeException(), isNull);
    final row = find.byType(AnswerRow);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: row, matching: find.byType(RichText)).first,
    );
    final text = paragraph.text.toPlainText();
    expect(text, contains('100,000'));
    expect(text, contains('99,999'));
    expect('units'.allMatches(text), hasLength(2));
    expect(paragraph.didExceedMaxLines, isFalse);
    final lineHeight =
        AppTextStyles.answerValue.fontSize! * AppTextStyles.answerValue.height!;
    expect(paragraph.size.height, lineHeight, reason: 'a single line');

    final fitted = tester.renderObject<RenderBox>(
      find.descendant(of: row, matching: find.byType(FittedBox)),
    );
    expect(
      paragraph.size.width,
      greaterThan(fitted.size.width),
      reason: 'scaled down to fit',
    );
  });
}
