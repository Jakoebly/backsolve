/// A Practice tile: one category of the Pick categories grid, or the
/// full-width "Multiple categories" entry below it.
///
/// A white card with a 1 dp border and radius `lg`, holding the name
/// (wrapping, never shrunk or cut) and a teal chevron, with the tune glyph
/// in front for Multiple categories. The whole tile is one tap target.
///
/// Every tile on the screen gets the **same** height H, from
/// [PracticeTile.sharedHeight]: the rows are separate widgets and the
/// Multiple categories tile sits apart from them, so nothing in the layout
/// would otherwise keep them equal when a name wraps or the text is large.
/// H is measured from the real labels with the same padding [build] uses,
/// and is never below `AppSizes.practiceTileHeight`.
///
/// Every value is a theme token.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class PracticeTile extends StatelessWidget {
  const PracticeTile({
    super.key,
    required this.label,
    this.leadingIcon,
    required this.height,
    required this.onTap,
  });

  /// The label of the full-width tile below the grid.
  static const multipleCategoriesLabel = 'Multiple categories';

  final String label;

  /// `Icons.tune` for Multiple categories; null for a category.
  final IconData? leadingIcon;

  /// The shared height H.
  final double height;
  final VoidCallback onTap;

  static const double _paddingStart = AppSpacing.sm;
  /// `xxs`, not the mockup's `xs`: Roboto Bold lays out "Division &
  /// Ratios" at 118.3 dp, so `xs` (116 dp of text at 360 dp) would wrap a
  /// name the mockup keeps on one line. The chevron glyph's own inset still
  /// leaves it about 11 dp from the border.
  static const double _paddingEnd = AppSpacing.xxs;
  static const double _paddingVertical = AppSpacing.xs;
  static const double _leadingGap = AppSpacing.sm;

  /// The width left for the label in a tile [tileWidth] wide.
  static double _textWidth(double tileWidth, {required bool leading}) =>
      math.max(
        0,
        tileWidth -
            _paddingStart -
            _paddingEnd -
            AppSizes.iconChevron -
            (leading ? AppSizes.iconSm + _leadingGap : 0),
      );

  /// The shared height H: the largest content height of every [names]
  /// tile at [columnWidth] and of the Multiple categories tile at
  /// [fullWidth], never below `AppSizes.practiceTileHeight`.
  static double sharedHeight(
    BuildContext context, {
    required Iterable<String> names,
    required double columnWidth,
    required double fullWidth,
  }) {
    final defaultStyle = DefaultTextStyle.of(context);
    final style = defaultStyle.style.merge(AppTextStyles.categoryName);
    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);

    double contentHeight(
      String label,
      double tileWidth, {
      required bool leading,
    }) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: textDirection,
        textScaler: textScaler,
        textHeightBehavior: defaultStyle.textHeightBehavior,
      )..layout(maxWidth: _textWidth(tileWidth, leading: leading));
      final textHeight = painter.height;
      painter.dispose();
      final iconHeight = leading
          ? math.max(AppSizes.iconChevron, AppSizes.iconSm)
          : AppSizes.iconChevron;
      return math.max(textHeight, iconHeight) + 2 * _paddingVertical;
    }

    var result = AppSizes.practiceTileHeight;
    for (final name in names) {
      result = math.max(
        result,
        contentHeight(name, columnWidth, leading: false),
      );
    }
    return math.max(
      result,
      contentHeight(multipleCategoriesLabel, fullWidth, leading: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final leadingIcon = this.leadingIcon;
    return SizedBox(
      height: height,
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(
            color: AppColors.border,
            width: AppSizes.cardBorderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: _paddingStart,
              end: _paddingEnd,
              top: _paddingVertical,
              bottom: _paddingVertical,
            ),
            child: Row(
              children: [
                if (leadingIcon != null) ...[
                  Icon(
                    leadingIcon,
                    size: AppSizes.iconSm,
                    color: AppColors.ink,
                  ),
                  const SizedBox(width: _leadingGap),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.categoryName,
                    textAlign: TextAlign.start,
                  ),
                ),
                // No gap before it: the glyph's own inset is the gap.
                const Icon(
                  Icons.chevron_right,
                  size: AppSizes.iconChevron,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
