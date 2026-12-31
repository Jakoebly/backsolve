/// Practice's categories card (`practice_list.png`): a white card with a
/// 1 dp border and radius `lg`, holding the "CATEGORIES" label over one
/// [PracticeCategoryRow] per stored category, in display order, and a last
/// row, "Multiple categories", in teal, `xxs` lower. A 1 dp `border` line,
/// inset `md` on both sides, separates the rows.
///
/// Every row is a full-width tap target at least
/// `AppSizes.categoryRowHeight` tall. The card needs a bounded height, which
/// Practice stretches down to the bottom bar: the rows share it equally, so
/// a name that wraps (large text) grows every row and is never cut. With no
/// categories (still loading) the label is followed directly by Multiple
/// categories at its minimum height, which still works.
///
/// Every value is a theme token.
library;

import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'section_label.dart';

class PracticeCategoryCard extends StatelessWidget {
  const PracticeCategoryCard({
    super.key,
    required this.categories,
    required this.onCategory,
    required this.onMultiple,
  });

  /// The card's label (shown upper-case).
  static const label = 'Categories';

  final List<Category> categories;

  /// Opens Session Setup for one category.
  final ValueChanged<Category> onCategory;

  /// Opens Session Setup in custom mode.
  final VoidCallback onMultiple;

  @override
  Widget build(BuildContext context) {
    final multiple = PracticeCategoryRow(
      label: PracticeCategoryRow.multipleCategoriesLabel,
      accent: true,
      divider: false,
      onTap: onMultiple,
    );
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(
          color: AppColors.border,
          width: AppSizes.cardBorderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        // The last row's own height carries most of the bottom margin.
        padding: const EdgeInsets.only(
          top: AppSpacing.md,
          bottom: AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: SectionLabel(label, spacing: AppSizes.categoryLabelGap),
            ),
            for (final category in categories)
              Expanded(
                child: PracticeCategoryRow(
                  label: category.name,
                  onTap: () => onCategory(category),
                ),
              ),
            // The mockup sets Multiple categories 3.4 dp lower than the
            // row pitch would.
            const SizedBox(height: AppSpacing.xxs),
            // Alone (still loading) it keeps its height, not the whole card's.
            if (categories.isEmpty) multiple else Expanded(child: multiple),
          ],
        ),
      ),
    );
  }
}

/// One row of [PracticeCategoryCard]: the name and a teal chevron. The
/// whole row, across the card's full width, is one tap target.
class PracticeCategoryRow extends StatelessWidget {
  const PracticeCategoryRow({
    super.key,
    required this.label,
    this.accent = false,
    this.divider = true,
    required this.onTap,
  });

  /// The label of the last row.
  static const multipleCategoriesLabel = 'Multiple categories';

  final String label;

  /// Teal text: the Multiple categories row.
  final bool accent;

  /// A 1 dp `border` line along the bottom: every row but the last.
  final bool divider;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        // DecoratedBox, not Container: the line is painted inside the row
        // and adds no height.
        child: DecoratedBox(
          decoration: divider
              ? const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: AppColors.border,
                      width: AppSizes.cardBorderWidth,
                    ),
                  ),
                )
              : const BoxDecoration(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.categoryRowHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: accent
                          ? AppTextStyles.categoryRow.copyWith(
                              color: AppColors.primary,
                            )
                          : AppTextStyles.categoryRow,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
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
      ),
    );
  }
}
