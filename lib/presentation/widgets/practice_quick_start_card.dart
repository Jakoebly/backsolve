/// A quick start card on Practice: Mixed session (teal) or Weak spots
/// (white). Home keeps its own `QuickStartCard`; the two share tokens, not
/// a widget, because they have almost no structure in common.
///
/// The upper part holds the icon tile, the title over the subtitle and the
/// play circle. Below it, a full-width footer strip shows the saved
/// settings ([summary]) behind a tune glyph and ends in a chevron.
///
/// Two tap targets:
/// - the **whole card**, play circle included, starts the session
///   ([onStart]);
/// - the **footer strip** opens Session Setup to change and save the
///   settings ([onEditSettings]). It is nested inside the card's
///   [InkWell], so its recogniser enters the gesture arena first and wins
///   its own taps: one tap never does both.
///
/// While the preset is loading both callbacks are null and [summary] is
/// empty: nothing reacts and the card keeps its shape (102 dp at the default
/// text size).
library;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'play_button.dart';

class PracticeQuickStartCard extends StatelessWidget {
  const PracticeQuickStartCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.teal,
    required this.summary,
    required this.onStart,
    required this.onEditSettings,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  /// Teal (Mixed session) or white with a border (Weak spots).
  final bool teal;

  /// The saved settings, `settingsChip(config)`; `''` while loading.
  final String summary;

  /// Starts the session; null while loading.
  final VoidCallback? onStart;

  /// Opens Session Setup in save mode; null while loading.
  final VoidCallback? onEditSettings;

  @override
  Widget build(BuildContext context) {
    final foreground = teal ? AppColors.onPrimary : AppColors.ink;
    return Material(
      color: teal ? AppColors.primary : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.quickStartHeaderHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Container(
                      width: AppSizes.quickStartIconTile,
                      height: AppSizes.quickStartIconTile,
                      decoration: BoxDecoration(
                        color: teal
                            ? AppColors.onPrimaryChip
                            : AppColors.surfaceMuted,
                        borderRadius: AppRadius.iconTileAll,
                      ),
                      child: Icon(
                        icon,
                        size: AppSizes.quickStartIconGlyph,
                        color: foreground,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: teal
                                ? AppTextStyles.optionTitle.copyWith(
                                    color: AppColors.onPrimary,
                                  )
                                : AppTextStyles.optionTitle,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            subtitle,
                            style: teal
                                ? AppTextStyles.quickStartSummary
                                : AppTextStyles.subtitle,
                          ),
                        ],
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
            ),
            _FooterStrip(
              title: title,
              summary: summary,
              teal: teal,
              onTap: onEditSettings,
            ),
          ],
        ),
      ),
    );
  }
}

/// The settings strip along the card's bottom edge: `primaryFooter` on
/// teal, `surfaceMuted` under a 1 dp `border` line on white. The line is a
/// foreground decoration, painted inside the strip, so it adds no height.
class _FooterStrip extends StatelessWidget {
  const _FooterStrip({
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
    final strip = Ink(
      color: teal ? AppColors.primaryFooter : AppColors.surfaceMuted,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizes.quickStartFooterHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.tune,
                  size: AppSizes.iconChip,
                  color: teal ? AppColors.onPrimary : AppColors.ink,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    summary,
                    style: teal
                        ? AppTextStyles.chip.copyWith(
                            color: AppColors.onPrimary,
                          )
                        : AppTextStyles.chip,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Icons.chevron_right,
                  size: AppSizes.iconSm,
                  color: teal ? AppColors.onPrimary : AppColors.navInactive,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      label: '$title settings',
      value: summary,
      child: teal
          ? strip
          : DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: AppColors.border,
                    width: AppSizes.cardBorderWidth,
                  ),
                ),
              ),
              child: strip,
            ),
    );
  }
}
