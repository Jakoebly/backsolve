import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/practice_quick_start_card.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/line_count.dart';
import '../support/real_fonts.dart';

/// Every settings summary fits on one line in the footer strip of a
/// Practice quick start card on a 360 dp wide phone, in real Roboto (the
/// test font is far wider), and the card keeps its 68 + 34 = 102 dp. The
/// labels are every session type × adaptive or fixed × answer mode
/// ("Timed · Adaptive · Estimation" is the longest).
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

  for (final teal in [true, false]) {
    testWidgets('${teal ? 'Mixed session' : 'Weak spots'}: every summary '
        'takes one line and the card stays 102 dp (${labels.length} labels)', (
      tester,
    ) async {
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
                    title: teal ? 'Mixed session' : 'Weak spots',
                    subtitle: teal
                        ? 'All categories'
                        : 'Your weakest categories',
                    icon: teal ? Icons.shuffle : Icons.track_changes,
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
          tester.getSize(find.byType(PracticeQuickStartCard)).height,
          AppSizes.quickStartHeaderHeight + AppSizes.quickStartFooterHeight,
          reason: label,
        );
        expect(tester.takeException(), isNull, reason: label);
      }
    });
  }
}
