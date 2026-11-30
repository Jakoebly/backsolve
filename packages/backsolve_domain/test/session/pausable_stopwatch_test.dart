import 'package:backsolve_domain/src/session/pausable_stopwatch.dart';
import 'package:test/test.dart';

void main() {
  late Duration now;
  late PausableStopwatch stopwatch;

  void advance(int seconds) => now += Duration(seconds: seconds);

  setUp(() {
    now = const Duration(seconds: 100);
    stopwatch = PausableStopwatch(() => now);
  });

  test('reads zero and is not running before start', () {
    advance(5);
    expect(stopwatch.isRunning, isFalse);
    expect(stopwatch.elapsed, Duration.zero);
  });

  test('pause and resume before start do nothing', () {
    stopwatch
      ..pause()
      ..resume();
    advance(5);
    expect(stopwatch.isRunning, isFalse);
    expect(stopwatch.elapsed, Duration.zero);
  });

  test('measures from start', () {
    stopwatch.start();
    expect(stopwatch.isRunning, isTrue);
    advance(3);
    expect(stopwatch.elapsed, const Duration(seconds: 3));
  });

  test('a paused span adds nothing', () {
    stopwatch.start();
    advance(3);
    stopwatch.pause();
    expect(stopwatch.isRunning, isFalse);
    advance(5);
    expect(stopwatch.elapsed, const Duration(seconds: 3));
    stopwatch.resume();
    expect(stopwatch.isRunning, isTrue);
    advance(2);
    expect(stopwatch.elapsed, const Duration(seconds: 5));
    stopwatch.pause();
    advance(60);
    stopwatch.resume();
    advance(1);
    expect(stopwatch.elapsed, const Duration(seconds: 6));
  });

  test('a repeated pause is a no-op', () {
    stopwatch.start();
    advance(3);
    stopwatch.pause();
    advance(4);
    stopwatch.pause();
    stopwatch.resume();
    advance(1);
    expect(stopwatch.elapsed, const Duration(seconds: 4));
  });

  test('a repeated resume is a no-op (it does not restart the span)', () {
    stopwatch.start();
    advance(3);
    stopwatch.resume();
    advance(2);
    expect(stopwatch.elapsed, const Duration(seconds: 5));
  });

  test('a second start is a no-op, running or paused', () {
    stopwatch.start();
    advance(3);
    stopwatch.start();
    advance(1);
    expect(stopwatch.elapsed, const Duration(seconds: 4));
    stopwatch
      ..pause()
      ..start();
    advance(10);
    expect(stopwatch.isRunning, isFalse);
    expect(stopwatch.elapsed, const Duration(seconds: 4));
  });

  test('sub-second readings are exact', () {
    stopwatch.start();
    now += const Duration(milliseconds: 1250);
    stopwatch.pause();
    now += const Duration(milliseconds: 999);
    stopwatch.resume();
    now += const Duration(microseconds: 7);
    expect(
      stopwatch.elapsed,
      const Duration(milliseconds: 1250, microseconds: 7),
    );
  });
}
