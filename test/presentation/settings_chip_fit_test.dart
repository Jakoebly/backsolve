import 'package:backsolve/presentation/theme/app_theme.dart';
import 'package:backsolve/presentation/widgets/quick_start_card.dart';
import 'package:backsolve/presentation/widgets/settings_chip.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/real_fonts.dart';

/// Every settings chip label fits on one line, with no "…", in a Practice
/// quick start card on a 360 dp wide phone, in real Roboto (the test font
/// is far wider). The labels name the session type since 2026-12-01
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
    testWidgets('${teal ? 'Mixed session' : 'Weak spots'}: every label fits '
        '(${labels.length} labels)', (tester) async {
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
                  child: QuickStartCard(
                    overline: teal ? 'Mixed session' : 'Weak spots',
                    title: teal ? 'All categories' : 'Weakest categories',
                    teal: teal,
                    chip: SettingsChip(
                      label: label,
                      onTeal: teal,
                      onTap: () {},
                    ),
                    playSize: AppSizes.playCircleSm,
                    onPlay: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(label),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
      }
    });
  }
}
