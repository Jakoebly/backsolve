import 'package:backsolve/presentation/feedback/answer_feedback.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The answer haptics per platform (user requests, 2026-12-01: the first
/// set was barely noticeable, the built-in heavy click still too weak).
/// Android plays its own full-strength pattern through MainActivity's
/// channel and falls back to the built-in heavy click (`LONG_PRESS`, sent
/// by [HapticFeedback.vibrate] without a type) only when that channel
/// fails; iOS plays the outcome notifications, never the system buzz.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Requests to Flutter's built-in haptics: the method and its argument.
  final builtIn = <(String, Object?)>[];

  /// Patterns sent to MainActivity's channel.
  final waveforms = <Object?>[];

  void answerWaveforms() =>
      messenger.setMockMethodCallHandler(AnswerHaptics.channel, (call) async {
        expect(call.method, 'waveform');
        waveforms.add(call.arguments);
        return true;
      });

  setUp(() {
    builtIn.clear();
    waveforms.clear();
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      builtIn.add((call.method, call.arguments));
      return null;
    });
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(SystemChannels.platform, null)
      ..setMockMethodCallHandler(AnswerHaptics.channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  const heavyClick = ('HapticFeedback.vibrate', null);

  test('Android: one 35 ms pulse for correct; two 45 ms pulses, starting '
      '120 ms apart, for incorrect; all at full strength', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    answerWaveforms();
    await AnswerHaptics.correct();
    await AnswerHaptics.incorrect();
    expect(waveforms, [
      {
        'timings': [0, 35],
        'amplitudes': [0, 255],
      },
      {
        'timings': [0, 45, 75, 45],
        'amplitudes': [0, 255, 0, 255],
      },
    ]);
    expect(builtIn, isEmpty, reason: 'no built-in click on top');
  });

  test('Android without the channel: the built-in heavy click, once for '
      'correct and twice for incorrect', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    // No handler on the channel: MissingPluginException, as without the
    // native side.
    await AnswerHaptics.correct();
    expect(builtIn, [heavyClick]);

    builtIn.clear();
    final watch = Stopwatch()..start();
    await AnswerHaptics.incorrect();
    expect(builtIn, [heavyClick, heavyClick]);
    expect(watch.elapsed, greaterThanOrEqualTo(AnswerHaptics.doubleClickGap));
  });

  test('Android: a channel error also falls back to the heavy click', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    messenger.setMockMethodCallHandler(
      AnswerHaptics.channel,
      (call) async => throw PlatformException(code: 'bad_args'),
    );
    await AnswerHaptics.correct();
    expect(builtIn, [heavyClick]);
  });

  test('iOS: the success and error notifications', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    answerWaveforms();
    await AnswerHaptics.correct();
    await AnswerHaptics.incorrect();
    expect(builtIn, [
      ('HapticFeedback.vibrate', 'HapticFeedbackType.successNotification'),
      ('HapticFeedback.vibrate', 'HapticFeedbackType.errorNotification'),
    ]);
    expect(waveforms, isEmpty);
  });
}
