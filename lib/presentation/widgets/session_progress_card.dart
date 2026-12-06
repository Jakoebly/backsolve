import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/foundation.dart' show listEquals;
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

/// A timed session (FR-021): "{k} answered", the clock as m:ss in teal with
/// even-width digits, and a bar at the remaining share of the 60 seconds.
/// From 0:10 the clock and the bar are red (`question_final_seconds.png`).
final class TimedProgress extends ProgressCardData {
  const TimedProgress({required this.answeredCount, required this.remaining});

  /// Answers submitted so far; increases on Submit.
  final int answeredCount;

  /// The time left on the clock.
  final Duration remaining;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimedProgress &&
          other.answeredCount == answeredCount &&
          other.remaining == remaining;

  @override
  int get hashCode => Object.hash(answeredCount, remaining);
}

/// An open session (FR-022): "Question n" in bold, "{c} correct", and a
/// strip of the latest answers (`question_open.png`). A new answer's slice
/// and the count change on Submit; the question number when the next
/// question appears.
final class OpenProgress extends ProgressCardData {
  const OpenProgress({
    required this.questionNumber,
    required this.correctCount,
    required this.recentOutcomes,
  });

  /// The number of the question on screen, from 1.
  final int questionNumber;

  /// Correct answers so far.
  final int correctCount;

  /// The latest outcomes (true = correct), oldest first, at most
  /// [OutcomeStrip.sliceCount].
  final List<bool> recentOutcomes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpenProgress &&
          other.questionNumber == questionNumber &&
          other.correctCount == correctCount &&
          listEquals(other.recentOutcomes, recentOutcomes);

  @override
  int get hashCode =>
      Object.hash(questionNumber, correctCount, Object.hashAll(recentOutcomes));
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
      TimedProgress(:final answeredCount, :final remaining) => _timed(
        answeredCount,
        remaining,
      ),
      OpenProgress(
        :final questionNumber,
        :final correctCount,
        :final recentOutcomes,
      ) =>
        (
          Text(
            'Question $questionNumber',
            style: AppTextStyles.progressLabelStrong,
          ),
          Text('$correctCount correct', style: AppTextStyles.progressLabel),
          OutcomeStrip(outcomes: recentOutcomes),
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

  static (Widget, Widget, Widget) _timed(int answeredCount, Duration left) {
    final color = isFinalSeconds(left) ? AppColors.alert : AppColors.primary;
    final total = SessionEngine.timedDuration;
    return (
      Text('$answeredCount answered', style: AppTextStyles.progressLabel),
      Text(
        formatClock(left),
        style: AppTextStyles.clock.copyWith(color: color),
      ),
      ProgressBar(
        fraction: left.inMicroseconds / total.inMicroseconds,
        color: color,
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

/// The open session's strip (FR-022, `question_open.png`): one fully
/// rounded `progressTrack` track holding [sliceCount] equal slices,
/// separated by `stripGap`. Slice i shows outcome i, oldest on the left:
/// `primary` for correct, `alert` for wrong; a slice without an outcome
/// stays the track colour. Only the track's two ends are rounded, so a
/// filled slice has square edges against its neighbours, as in the mockup.
class OutcomeStrip extends StatelessWidget {
  const OutcomeStrip({super.key, required this.outcomes})
    : assert(outcomes.length <= sliceCount, 'at most $sliceCount outcomes');

  /// The latest outcomes (true = correct), oldest first.
  final List<bool> outcomes;

  /// The strip always has this many slices.
  static const int sliceCount = LiveSession.recentOutcomeWindow;

  /// The fill of a slice: [outcome] `null` is an empty slice.
  static Color sliceColor(bool? outcome) => switch (outcome) {
    true => AppColors.primary,
    false => AppColors.alert,
    null => AppColors.progressTrack,
  };

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.fullAll,
      child: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.progressTrack),
        child: SizedBox(
          height: AppSizes.progressTrackHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < sliceCount; i++) ...[
                if (i > 0) const SizedBox(width: AppSizes.stripGap),
                Expanded(
                  child: ColoredBox(
                    color: sliceColor(i < outcomes.length ? outcomes[i] : null),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
