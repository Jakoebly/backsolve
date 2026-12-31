/// A quick start card on Practice (`practice_list.png`): All categories
/// (teal) or Weakest categories (white with a border). Home keeps its own
/// `QuickStartCard`; the two share tokens, not a widget.
///
/// The upper part holds the "⚡ QUICK START" overline over the [title] on
/// the left and the play circle on the right. Below it, a full-width
/// settings pill shows the saved settings ([summary]) behind a tune glyph
/// and ends in "Edit ›".
///
/// Two tap targets:
/// - the **whole card**, play circle included, starts the session
///   ([onStart]);
/// - the **settings pill** opens Session Setup to change and save the
///   settings ([onEditSettings]). It is nested inside the card's
///   [InkWell], so its recogniser enters the gesture arena first and wins
///   its own taps: one tap never does both.
///
/// While the preset is loading both callbacks are null and [summary] is
/// empty: nothing reacts and the card keeps its shape (120 dp at the
/// default text size).
library;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'play_button.dart';
import 'section_label.dart';

class PracticeQuickStartCard extends StatelessWidget {
  const PracticeQuickStartCard({
    super.key,
    required this.title,
    required this.teal,
    required this.summary,
    required this.onStart,
    required this.onEditSettings,
  });

  /// The overline both cards carry.
  static const overline = 'Quick start';

  /// The label before the pill's chevron.
  static const editLabel = 'Edit';

  /// "All categories" or "Weakest categories". Also names the settings
  /// pill for screen readers ("‹title› settings").
  final String title;

  /// Teal (All categories) or white with a border (Weakest categories).
  final bool teal;

  /// The saved settings, `settingsChip(config)`; `''` while loading.
  final String summary;

  /// Starts the session; null while loading.
  final VoidCallback? onStart;

  /// Opens Session Setup in save mode; null while loading.
  final VoidCallback? onEditSettings;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: teal ? AppColors.primary : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: teal
            ? BorderSide.none
            : const BorderSide(
                color: AppColors.border,
                width: AppSizes.cardBorderWidth,
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onStart,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.quickStartHeaderHeight,
                ),
                child: Row(
                  children: [
                    Expanded(
                      // The texts sit `md` from the card's edge, the play
                      // circle and the pill `sm`.
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.xxs,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SectionLabel(
                              overline,
                              icon: Icons.bolt_rounded,
                              color: teal
                                  ? AppColors.onPrimary
                                  : AppColors.textSecondary,
                              spacing: AppSpacing.sm,
                            ),
                            Text(
                              title,
                              style: teal
                                  ? AppTextStyles.cardTitle.copyWith(
                                      color: AppColors.onPrimary,
                                    )
                                  : AppTextStyles.cardTitle,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    PlayButton(
                      size: AppSizes.playCircleSm,
                      onTeal: teal,
                      onTap: onStart,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _SettingsPill(
                title: title,
                summary: summary,
                teal: teal,
                onTap: onEditSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The rounded settings pill: `onPrimaryPill` under an `onPrimaryPillBorder`
/// outline on teal, `surfaceMuted` under a `border` outline on white. The
/// outline is painted inside the pill, so it adds no height.
class _SettingsPill extends StatelessWidget {
  const _SettingsPill({
    required this.title,
    required this.summary,
    required this.teal,
    required this.onTap,
  });

  final String title;
  final String summary;
  final bool teal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final strong = teal ? AppColors.onPrimary : AppColors.ink;
    final muted = teal ? AppColors.onPrimary : AppColors.navInactive;
    return Semantics(
      button: true,
      label: '$title settings',
      value: summary,
      child: Material(
        color: teal ? AppColors.onPrimaryPill : AppColors.surfaceMuted,
        shape: StadiumBorder(
          side: BorderSide(
            color: teal ? AppColors.onPrimaryPillBorder : AppColors.border,
            width: AppSizes.cardBorderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.quickStartPillHeight,
            ),
            child: Padding(
              // The chevron glyph's own inset adds to the end padding.
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.sm,
                end: AppSpacing.xs,
                top: AppSpacing.xxs,
                bottom: AppSpacing.xxs,
              ),
              child: Row(
                children: [
                  Icon(Icons.tune, size: AppSizes.iconChip, color: strong),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      summary,
                      style: AppTextStyles.quickStartPill.copyWith(
                        color: strong,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    PracticeQuickStartCard.editLabel,
                    style: AppTextStyles.quickStartPill.copyWith(color: muted),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Icon(
                    Icons.chevron_right,
                    size: AppSizes.iconSm,
                    color: muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
