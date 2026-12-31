import 'package:flutter/rendering.dart';

/// The number of laid-out lines of [paragraph]: the distinct line tops of
/// the boxes covering its whole text. `RenderParagraph` exposes no line
/// metrics of its own.
int lineCount(RenderParagraph paragraph) {
  final length = paragraph.text.toPlainText().length;
  if (length == 0) return 0;
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: length),
  );
  return {for (final box in boxes) box.top.round()}.length;
}
