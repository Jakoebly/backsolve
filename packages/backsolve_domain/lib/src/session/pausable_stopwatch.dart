/// A stopwatch on an injected monotonic clock that can be paused and
/// resumed (research R-07). One runs per question, from the moment the
/// question is shown until Submit, paused while the end-session sheet is
/// open or the app is in the background.
///
/// Pure Dart with no `Timer`: it only reads [now] when asked.
final class PausableStopwatch {
  /// [now] is a monotonic reading, e.g. the app's `monotonicClockProvider`
  /// or a test's fake clock.
  PausableStopwatch(this._now);

  final Duration Function() _now;

  Duration _banked = Duration.zero;
  Duration? _runningSince;
  bool _started = false;

  /// Starts measuring. A no-op once started (running or paused).
  void start() {
    if (_started) return;
    _started = true;
    _runningSince = _now();
  }

  /// Stops measuring and keeps the time so far. A no-op unless running.
  void pause() {
    final since = _runningSince;
    if (since == null) return;
    _banked += _now() - since;
    _runningSince = null;
  }

  /// Measures again after [pause]; the paused span adds nothing. A no-op
  /// unless paused (so it never starts a stopwatch that was not started).
  void resume() {
    if (!_started || _runningSince != null) return;
    _runningSince = _now();
  }

  /// Whether the stopwatch is started and not paused.
  bool get isRunning => _runningSince != null;

  /// The measured time: every running span so far, including the current
  /// one.
  Duration get elapsed {
    final since = _runningSince;
    return since == null ? _banked : _banked + (_now() - since);
  }
}
