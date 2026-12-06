import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'answer_pill.dart';

/// What the answer row shows (FR-011, FR-017). Values are keypad text, with
/// or without thousands separators; the row groups them for display.
sealed class AnswerRowState {
  const AnswerRowState();

  /// Nothing typed: the caret and the placeholder.
  const factory AnswerRowState.empty() = AnswerRowEmpty;

  /// Typing: the value, the caret, the unit.
  const factory AnswerRowState.typing(String text) = AnswerRowTyping;

  /// Feedback, correct: the value and the unit, no caret.
  const factory AnswerRowState.correct(String text) = AnswerRowCorrect;

  /// Feedback, incorrect: the struck typed value, then the expected one.
  const factory AnswerRowState.incorrect({
    required String typed,
    required String expected,
  }) = AnswerRowIncorrect;
}

final class AnswerRowEmpty extends AnswerRowState {
  const AnswerRowEmpty();

  @override
  bool operator ==(Object other) => other is AnswerRowEmpty;

  @override
  int get hashCode => (AnswerRowEmpty).hashCode;
}

final class AnswerRowTyping extends AnswerRowState {
  const AnswerRowTyping(this.text);

  final String text;

  @override
  bool operator ==(Object other) =>
      other is AnswerRowTyping && other.text == text;

  @override
  int get hashCode => Object.hash(AnswerRowTyping, text);
}

final class AnswerRowCorrect extends AnswerRowState {
  const AnswerRowCorrect(this.text);

  final String text;

  @override
  bool operator ==(Object other) =>
      other is AnswerRowCorrect && other.text == text;

  @override
  int get hashCode => Object.hash(AnswerRowCorrect, text);
}

final class AnswerRowIncorrect extends AnswerRowState {
  const AnswerRowIncorrect({required this.typed, required this.expected});

  /// As typed; shown struck through in red.
  final String typed;

  /// The expected answer at its displayed precision.
  final String expected;

  @override
  bool operator ==(Object other) =>
      other is AnswerRowIncorrect &&
      other.typed == typed &&
      other.expected == expected;

  @override
  int get hashCode => Object.hash(AnswerRowIncorrect, typed, expected);
}

/// The answer row (FR-011, FR-017; feature 003 theme-tokens.md §7 "Answer
/// row"): `answerRowHeight` tall, so the screen never jumps between states,
/// on an `answerUnderline` that is `primary` while answering, `ink` when
/// correct and `incorrect` when wrong. The value, the caret and the unit
/// share a baseline; the mode pill (or, in feedback, the result pill) sits
/// at the right end.
///
/// The content shrinks to fit (`FittedBox`, scale down) rather than wrap,
/// so "100,000 units" next to "99,999 units" stays on one line.
class AnswerRow extends StatelessWidget {
  const AnswerRow({
    super.key,
    required this.state,
    required this.unit,
    required this.modeLabel,
  });

  final AnswerRowState state;

  /// The question's unit suffix, or `null` for none.
  final String? unit;

  /// "Exact" or "Estimation".
  final String modeLabel;

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    final underline = switch (state) {
      AnswerRowEmpty() || AnswerRowTyping() => AppColors.primary,
      AnswerRowCorrect() => AppColors.ink,
      AnswerRowIncorrect() => AppColors.incorrect,
    };
    final pill = switch (state) {
      AnswerRowEmpty() || AnswerRowTyping() => AnswerModePill(modeLabel),
      AnswerRowCorrect() => const ResultPill.correct(),
      AnswerRowIncorrect() => const ResultPill.incorrect(),
    };
    final value = AppTextStyles.answerValue;
    // The row's line: as tall as the answer value, so every state centres
    // its content (and the pill) on the same line.
    final lineHeight = value.fontSize! * value.height!;

    // A fixed height also keeps the row out of the screen's intrinsic-height
    // pass, which inline widgets aligned to a baseline do not support.
    return SizedBox(
      height: AppSizes.answerRowHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: underline,
              width: AppSizes.answerUnderline,
            ),
          ),
        ),
        child: Padding(
          // `xs` above the underline puts the value's baseline 19 px over it
          // at 1.2 px/dp, as in question_fixed.png.
          padding: const EdgeInsets.only(
            left: AppSpacing.xxs,
            bottom: AppSizes.answerUnderline + AppSpacing.xs,
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: lineHeight,
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: _content(state),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  pill,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(AnswerRowState state) {
    return switch (state) {
      AnswerRowEmpty() => const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Caret(height: AppSizes.caretHeightPlaceholder),
          SizedBox(width: AppSpacing.xs),
          Text('Type your answer here', style: AppTextStyles.answerPlaceholder),
        ],
      ),
      AnswerRowTyping(:final text) => _line([..._value(text, caret: true)]),
      AnswerRowCorrect(:final text) => _line([..._value(text, caret: false)]),
      AnswerRowIncorrect(:final typed, :final expected) => _line([
        ..._value(typed, caret: false, struck: true),
        const WidgetSpan(child: SizedBox(width: AppSpacing.xl)),
        ..._value(expected, caret: false),
      ]),
    };
  }

  /// One line of text, never wrapped: the `FittedBox` shrinks it instead.
  static Widget _line(List<InlineSpan> spans) =>
      Text.rich(TextSpan(children: spans), maxLines: 1, softWrap: false);

  /// A value, the caret slot (the caret, or a gap of its width so the unit
  /// does not move when it hides), and the unit.
  List<InlineSpan> _value(
    String text, {
    required bool caret,
    bool struck = false,
  }) {
    final unit = this.unit;
    return [
      TextSpan(
        text: formatAnswerText(text),
        style: struck
            ? AppTextStyles.answerValue.copyWith(
                color: AppColors.incorrect,
                decoration: TextDecoration.lineThrough,
                decorationColor: AppColors.incorrect,
                decorationThickness: 2,
              )
            : AppTextStyles.answerValue,
      ),
      WidgetSpan(
        alignment: PlaceholderAlignment.aboveBaseline,
        baseline: TextBaseline.alphabetic,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
          child: caret
              ? const _Caret(height: AppSizes.caretHeight)
              : const SizedBox(width: AppSizes.caretWidth),
        ),
      ),
      if (unit != null) TextSpan(text: unit, style: AppTextStyles.answerUnit),
    ];
  }
}

/// The static (non-blinking) teal caret.
class _Caret extends StatelessWidget {
  const _Caret({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSizes.caretWidth,
      height: height,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: AppRadius.fullAll,
        ),
      ),
    );
  }
}
