import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/practice_quick_start_card.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/line_count.dart';
import '../support/real_fonts.dart';

/// Every settings summary fits on one line in the settings pill of a
/// Practice quick start card on a 360 dp wide phone, beside "Edit", in
/// real Roboto (the test font is far wider), and the card keeps its
/// 12 + 50 + 12 + 34 + 12 = 120 dp. The labels are every session type ×
/// adaptive or fixed × answer mode ("Timed · Adaptive · Estimation" is the
/// longest).
void main() {
  late bool fontsLoaded;

  setUpAll(() async {
    fontsLoaded = await loadRealFonts();
  });

  final labels = {
    for (final type in SessionType.values)
      for (final difficulty in <DifficultySetting>[
        const AdaptiveDifficultySetting(DifficultyLevel.l3),
        const FixedDifficultySetting(DifficultyLevel.l3),
      ])
        for (final answerMode in AnswerMode.values)
          settingsChip(
            SessionConfig(
              type: type,
              difficulty: difficulty,
              answerMode: answerMode,
              categoryIds: const ['percentages'],
              presetKind: PresetKind.all,
            ),
          ),
  };

  const cardHeight =
      AppSpacing.sm * 3 +
      AppSizes.quickStartHeaderHeight +
      AppSizes.quickStartPillHeight;

  for (final teal in [true, false]) {
    final title = teal ? 'All categories' : 'Weakest categories';
    testWidgets('$title: every summary takes one line beside "Edit" and the '
        'card stays 120 dp (${labels.length} labels)', (tester) async {
      if (!fontsLoaded) {
        markTestSkipped('Roboto not found in the Flutter SDK cache');
        return;
      }
      tester.view
        ..physicalSize = const Size(360, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      for (final label in labels) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: Scaffold(
              body: Padding(
                // Practice's horizontal screen padding.
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Center(
                  child: PracticeQuickStartCard(
                    title: title,
                    teal: teal,
                    summary: label,
                    onStart: () {},
                    onEditSettings: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(label),
        );
        expect(lineCount(paragraph), 1, reason: label);
        expect(
          tester.getRect(find.text(label)).right,
          lessThan(tester.getRect(find.text('Edit')).left),
          reason: label,
        );
        expect(
          tester.getSize(find.byType(PracticeQuickStartCard)).height,
          cardHeight,
          reason: label,
        );
        expect(tester.takeException(), isNull, reason: label);
      }
    });
  }
}
