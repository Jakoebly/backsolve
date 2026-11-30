/// A hand-driven monotonic clock for widget and controller tests
/// (specs/003-question-answering research R-07).
///
/// Pass the [now] tear-off wherever a `Duration Function()` is expected,
/// e.g. as the override of `monotonicClockProvider`, and move time with
/// [advance] (usually together with `tester.pump(d)`).
class FakeMonotonicClock {
  Duration _now = Duration.zero;

  /// The current reading. Starts at [Duration.zero].
  Duration now() => _now;

  /// Moves the clock forward by [d].
  void advance(Duration d) {
    if (d.isNegative) {
      throw ArgumentError.value(d, 'd', 'a monotonic clock never goes back');
    }
    _now += d;
  }
}
