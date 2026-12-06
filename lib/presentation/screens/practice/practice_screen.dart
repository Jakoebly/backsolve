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
import '../../widgets/practice_quick_start_card.dart';
import '../../widgets/practice_tile.dart';
import '../../widgets/section_label.dart';

/// Practice (`docs/mockups_screens/practice.png`, FR-012, FR-015–FR-018):
/// the title, the QUICK START section — the Mixed session and Weak spots
/// cards — and the PICK CATEGORIES section — the two-column grid of every
/// stored category in display order, an "or" divider and the Multiple
/// categories tile. Each entry opens Session Setup through the route table
/// (FR-018).
///
/// The quick start cards are taller than the mockup's (102 dp instead of
/// 91, 12 dp apart, on request), the tiles shorter (52 dp instead of 54)
/// and several gaps tighter. At the default text size the content fits a
/// 360 × 800 dp phone with about 7 dp to spare; a Galaxy S23 (360 × 780,
/// gesture navigation) scrolls by about 13 dp. Any spare height stays
/// below the content, which is anchored at the top.
///
/// The scrolling is Home's: when the content fits, a drag over-scrolls, so
/// the content stretches toward the drag and springs back. When it cannot
/// fit (more categories, large text, landscape, split screen), it scrolls
/// for real under the floating bottom bar, whose opaque strip hides what
/// passes beneath it, and the bottom padding brings the last tile `sm`
/// clear of the bar.
///
/// The grid is built as rows of two, and every tile, Multiple categories
/// included, shares one height H measured from the real labels
/// (`PracticeTile.sharedHeight`), so the rows stay equal when a name wraps
/// or the text is large.
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Loading or unavailable: the same layout with an empty grid (SC-001).
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            // Clear the floating bar and its bottom margin, plus `sm`, so
            // the last tile never sits flush against the bar.
            AppSizes.navBarHeight + AppSpacing.md + AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Practice', style: AppTextStyles.screenTitle),
              const SizedBox(height: AppSpacing.md),
              const SectionLabel('Quick start', spacing: AppSpacing.xs),
              // practice.png: the shuffle glyph on teal, the bullseye on white.
              const _QuickStart(
                kind: PresetKind.all,
                title: 'Mixed session',
                subtitle: 'All categories',
                icon: Icons.shuffle,
                teal: true,
              ),
              const SizedBox(height: AppSpacing.sm),
              const _QuickStart(
                kind: PresetKind.weakest,
                title: 'Weak spots',
                subtitle: 'Your weakest categories',
                icon: Icons.track_changes,
                teal: false,
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionLabel('Pick categories', spacing: AppSpacing.xs),
              _PickCategories(categories: categories),
            ],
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
/// footer strip, which shows those settings, opens Session Setup to change
/// and save them. The Mixed session settings are also Home's.
///
/// While the preset is loading the card keeps its shape, with an empty
/// footer, and nothing on it reacts: the card, the play circle and the
/// strip are all inert until the settings are known.
class _QuickStart extends ConsumerWidget {
  const _QuickStart({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.teal,
  });

  final PresetKind kind;
  final String title;
  final String subtitle;
  final IconData icon;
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
      subtitle: subtitle,
      icon: icon,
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

/// The Pick categories section below its label: every stored category in
/// display order, two per row, each a name-only [PracticeTile] that opens
/// Session Setup for that category; then an "or" divider and the
/// full-width Multiple categories tile, which opens it in custom mode.
///
/// Every tile, Multiple categories included, gets the same height H from
/// [PracticeTile.sharedHeight], measured from the real labels at the real
/// widths, so the rows and the bottom tile stay equal when a name wraps or
/// the text is large. A lone last tile keeps its column width. With no
/// categories (still loading) there are no rows, no spinner and no message:
/// the divider and Multiple categories follow the label directly and still
/// work.
class _PickCategories extends StatelessWidget {
  const _PickCategories({required this.categories});

  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnWidth = (constraints.maxWidth - AppSpacing.xs) / 2;
        final height = PracticeTile.sharedHeight(
          context,
          names: categories.map((category) => category.name),
          columnWidth: columnWidth,
          fullWidth: constraints.maxWidth,
        );

        Widget tile(Category category) => PracticeTile(
          label: category.name,
          height: height,
          onTap: () => openSessionSetup(context, {
            SessionSetupParams.mode: PresetKind.category.name,
            SessionSetupParams.category: category.id,
          }),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var row = 0; row < categories.length; row += 2) ...[
              if (row > 0) const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(child: tile(categories[row])),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: row + 1 < categories.length
                        ? tile(categories[row + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
            if (categories.isNotEmpty) const SizedBox(height: AppSpacing.xs),
            const _OrDivider(),
            const SizedBox(height: AppSpacing.xs),
            PracticeTile(
              label: PracticeTile.multipleCategoriesLabel,
              leadingIcon: Icons.tune,
              height: height,
              onTap: () => openSessionSetup(context, {
                SessionSetupParams.mode: PresetKind.custom.name,
              }),
            ),
          ],
        );
      },
    );
  }
}

/// A thin `border` line on each side of a caption "or", as tall as the
/// caption line box.
class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: ColoredBox(
        color: AppColors.border,
        child: SizedBox(height: AppSizes.cardBorderWidth),
      ),
    );
    return const Row(
      children: [
        line,
        SizedBox(width: AppSpacing.xs),
        Text('or', style: AppTextStyles.caption),
        SizedBox(width: AppSpacing.xs),
        line,
      ],
    );
  }
}
