import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_card.dart';

/// What the progress card shows; one variant per session type (FR-009).
sealed class ProgressCardData {
  const ProgressCardData();
}

/// A fixed set (FR-020): "n of 20" with the n in bold, "{20 − n} left", and
/// a teal bar at the share of the 20 questions already answered. The bar
/// moves on Submit ([answeredCount]); the labels when the next question
/// appears ([questionNumber]).
final class FixedProgress extends ProgressCardData {
  const FixedProgress({
    required this.questionNumber,
    required this.answeredCount,
  });

  /// The number of the question on screen, from 1.
  final int questionNumber;

  /// Answers submitted so far.
  final int answeredCount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FixedProgress &&
          other.questionNumber == questionNumber &&
          other.answeredCount == answeredCount;

  @override
  int get hashCode => Object.hash(questionNumber, answeredCount);
}

/// The card under the session header (feature 003 theme-tokens.md §7
/// "Progress card"): a row of two labels, then the progress track.
class SessionProgressCard extends StatelessWidget {
  const SessionProgressCard({super.key, required this.data});

  final ProgressCardData data;

  static final int _fixedTotal = SessionType.fixedSet.questionCount!;

  @override
  Widget build(BuildContext context) {
    final (Widget left, Widget right, Widget track) = switch (data) {
      FixedProgress(:final questionNumber, :final answeredCount) => (
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$questionNumber',
                style: AppTextStyles.progressLabelStrong,
              ),
              TextSpan(text: ' of $_fixedTotal'),
            ],
          ),
          style: AppTextStyles.progressLabel,
        ),
        Text(
          '${_fixedTotal - questionNumber} left',
          style: AppTextStyles.progressLabel,
        ),
        ProgressBar(
          fraction: answeredCount / _fixedTotal,
          color: AppColors.primary,
        ),
      ),
    };
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [left, right],
          ),
          const SizedBox(height: AppSpacing.sm),
          track,
        ],
      ),
    );
  }
}

/// A fully rounded `progressTrack` track with a [color] fill from the left
/// over [fraction] (clamped to 0–1) of its width.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.progressTrackHeight,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.progressTrack,
          borderRadius: AppRadius.fullAll,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: fraction.clamp(0.0, 1.0),
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: AppRadius.fullAll,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
