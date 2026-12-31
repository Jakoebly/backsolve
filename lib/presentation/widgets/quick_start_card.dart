import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_card.dart';
import 'play_button.dart';
import 'section_label.dart';

/// Home's quick start card (FR-011, FR-012, theme-tokens.md §6): a teal
/// card with an optional overline and its glyph ("⚡ QUICK START"), the
/// title, an optional summary line ([subtitle]) under it, and the play
/// control on the right.
///
/// Home passes `title: 'Mixed session'`, the `quickStartSummary(...)` line
/// and `playSize: AppSizes.playCircleLg`. Practice has its own card,
/// `PracticeQuickStartCard`.
///
/// The **whole card** starts the session, not just the play control (user
/// request, 2026-09-24). A `null` [onPlay] leaves the card inert, which is
/// what Home passes while the preset is still loading.
class QuickStartCard extends StatelessWidget {
  const QuickStartCard({
    super.key,
    this.overline,
    this.overlineIcon,
    required this.title,
    this.subtitle,
    required this.playSize,
    required this.onPlay,
  });

  final String? overline;
  final IconData? overlineIcon;
  final String title;
  final String? subtitle;
  final double playSize;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final overline = this.overline;
    final subtitle = this.subtitle;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (overline != null)
          SectionLabel(
            overline,
            icon: overlineIcon,
            color: AppColors.onPrimarySubtle,
          ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.cardTitle.copyWith(
                      color: AppColors.onPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(subtitle, style: AppTextStyles.quickStartSummary),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            PlayButton(size: playSize, onTeal: true, onTap: onPlay),
          ],
        ),
      ],
    );
    return TealCard(onTap: onPlay, child: content);
  }
}
