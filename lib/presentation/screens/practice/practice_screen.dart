import 'dart:math' as math;

import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/app_routes.dart';
import '../../providers/category_providers.dart';
import '../../providers/session_preset_provider.dart';
import '../../providers/session_launcher.dart';
import '../../providers/session_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/practice_category_card.dart';
import '../../widgets/practice_quick_start_card.dart';

/// Practice (`docs/mockups_screens/practice_list.png`, FR-012,
/// FR-015–FR-018): the title, the All categories and Weakest categories
/// quick start cards, and the categories card — one row per stored
/// category in display order, then Multiple categories. Each entry opens
/// Session Setup through the route table (FR-018).
///
/// The layout is the mockup's, spaced out vertically on request (quick
/// start cards 120 dp instead of 113, rows 37 instead of 34.4, the cards 12
/// apart instead of 9). With the six seeded categories it fits without
/// scrolling at the default text size, from a Galaxy S23 (360 × 780,
/// gesture navigation) up. The categories card always reaches down to
/// `practiceCardGap` above the bottom bar: its rows share any spare height.
///
/// The scrolling is Home's: when the content fits, a drag over-scrolls, so
/// the content stretches toward the drag and springs back. When it cannot
/// fit (more categories, large text, landscape, split screen), it scrolls
/// for real under the floating bottom bar, whose opaque
/// strip hides what passes beneath it, and the bottom padding brings the
/// categories card `practiceCardGap` clear of the bar.
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  static const _padding = EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.lg,
    AppSpacing.lg,
    // Clear the floating bar and its bottom margin, plus the card gap, so
    // the categories card never sits flush against the bar.
    AppSizes.navBarHeight + AppSpacing.md + AppSizes.practiceCardGap,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Loading or unavailable: the same layout with no category rows
    // (SC-001).
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics(),
            ),
            padding: _padding,
            // At least the viewport tall, so the categories card can take the
            // spare height; taller content scrolls.
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(
                  0,
                  constraints.maxHeight - _padding.vertical,
                ),
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Practice', style: AppTextStyles.screenTitle),
                    const SizedBox(height: AppSpacing.md),
                    const _QuickStart(
                      kind: PresetKind.all,
                      title: 'All categories',
                      teal: true,
                    ),
                    const SizedBox(height: AppSizes.practiceCardGap),
                    const _QuickStart(
                      kind: PresetKind.weakest,
                      title: 'Weakest categories',
                      teal: false,
                    ),
                    const SizedBox(height: AppSizes.practiceCardGap),
                    Expanded(
                      child: PracticeCategoryCard(
                        categories: categories,
                        onCategory: (category) => openSessionSetup(context, {
                          SessionSetupParams.mode: PresetKind.category.name,
                          SessionSetupParams.category: category.id,
                        }),
                        onMultiple: () => openSessionSetup(context, {
                          SessionSetupParams.mode: PresetKind.custom.name,
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens Session Setup for [params] (FR-018, contracts/routes.md).
void openSessionSetup(BuildContext context, Map<String, String> params) {
  context.pushNamed(AppRoutes.sessionSetup, queryParameters: params);
}

/// One quick start card: a tap anywhere on the card, or on its play
/// circle, starts a session with its saved settings straight away; the
/// settings pill, which shows those settings, opens Session Setup to change
/// and save them. The All categories settings are also Home's Mixed
/// session.
///
/// While the preset is loading the card keeps its shape, with an empty
/// pill, and nothing on it reacts: the card, the play circle and the pill
/// are all inert until the settings are known.
class _QuickStart extends ConsumerWidget {
  const _QuickStart({
    required this.kind,
    required this.title,
    required this.teal,
  });

  final PresetKind kind;
  final String title;
  final bool teal;

  /// Records the session and opens the question screen on it, or shows
  /// "coming soon" with nothing recorded when none of the preset's
  /// categories has questions yet.
  Future<void> _start(
    BuildContext context,
    WidgetRef ref,
    SessionPreset preset,
  ) => launchSession(
    context,
    ref,
    config: preset.defaultConfig!,
    persist: () => ref.read(quickStartProvider).start(preset),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preset = ref
        .watch(sessionPresetProvider((kind: kind, categoryId: null)))
        .value;
    final config = preset?.defaultConfig;
    final ready = preset != null && config != null;

    return PracticeQuickStartCard(
      title: title,
      teal: teal,
      summary: config == null ? '' : settingsChip(config),
      onStart: ready ? () => _start(context, ref, preset) : null,
      onEditSettings: ready
          ? () =>
                openSessionSetup(context, {SessionSetupParams.mode: kind.name})
          : null,
    );
  }
}
