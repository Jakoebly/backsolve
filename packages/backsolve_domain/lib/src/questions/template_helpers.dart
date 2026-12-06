/// Content-agnostic helpers for question templates (research R-04).
///
/// Adding a template never edits this file: anything specific to one
/// template stays in that template's own file.
///
/// **For template authors**: compute each answer from integers wherever the
/// formula allows, e.g. in hundredths (`a * b` for "a % of b" is the answer
/// in hundredths) or tenths, and divide once at the end. Then [isWhole] and
/// [isRoundingTie] see the exact value instead of a binary-float neighbour
/// (`0.1 * 3` is `0.30000000000000004`), and a tie such as 18.75 is
/// detected reliably.
library;

import 'dart:math';

/// A uniformly chosen element of [values], which must not be empty.
T pick<T>(Random r, List<T> values) {
  if (values.isEmpty) throw ArgumentError.value(values, 'values', 'is empty');
  return values[r.nextInt(values.length)];
}

/// A uniformly chosen integer on the grid `from, from + step, …` that does
/// not exceed [to]. Both ends are inclusive when [to] is on the grid.
int pickOf(Random r, {required int from, required int to, int step = 1}) {
  if (step <= 0) throw ArgumentError.value(step, 'step', 'must be positive');
  if (to < from) throw ArgumentError('to ($to) is below from ($from)');
  final count = (to - from) ~/ step + 1;
  return from + r.nextInt(count) * step;
}

/// [n] with commas between thousands: `1240` → `1,240`, `-5000` → `-5,000`.
String groupThousands(int n) {
  final digits = n.abs().toString();
  final buffer = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// [value] with its integer part grouped and exactly [decimals] digits after
/// the point: `formatMoney(1240)` → `1,240`, `formatMoney(4.2, decimals: 1)`
/// → `4.2`, `formatMoney(5, decimals: 1)` → `5.0`. No currency sign: the
/// template text writes the `$`.
String formatMoney(num value, {int decimals = 0}) {
  if (decimals < 0) {
    throw ArgumentError.value(decimals, 'decimals', 'must not be negative');
  }
  final fixed = value.abs().toStringAsFixed(decimals);
  final point = fixed.indexOf('.');
  final whole = int.parse(point < 0 ? fixed : fixed.substring(0, point));
  final fraction = point < 0 ? '' : fixed.substring(point);
  final sign = value < 0 && double.parse(fixed) != 0 ? '-' : '';
  return '$sign${groupThousands(whole)}$fraction';
}

/// Tolerance for treating a computed `double` as an exact decimal.
const double _epsilon = 1e-9;

/// Whether [x] is a whole number, within 1e-9.
bool isWhole(double x) => (x - x.roundToDouble()).abs() < _epsilon;

/// Whether [x] sits exactly halfway between two values at its displayed
/// precision (research R-05): 0 decimals when [x] is whole, else 1. A whole
/// number is never a tie, so the check is whether [x] × 10 ends in a half:
/// `18.75` → true (between 18.7 and 18.8), `0.05` → true, `18.7` → false,
/// `4.5` → false (shown as is with one decimal), `12.0` → false.
bool isRoundingTie(double x) {
  if (isWhole(x)) return false;
  final tenths = x * 10;
  return (tenths - tenths.floorToDouble() - 0.5).abs() < _epsilon * 10;
}
