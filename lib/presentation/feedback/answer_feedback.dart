import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Sound and haptics after an answer is judged (FR-018, research R-01,
/// R-12). Screens and tests depend only on this interface; tests use a
/// recording fake, since platform plugins cannot run in widget tests.
abstract interface class AnswerFeedback {
  /// Readies both sounds so the first one plays without delay.
  Future<void> preload();

  /// One firm haptic click (when [haptics]) and the rising chime.
  Future<void> correct({required bool haptics});

  /// A double haptic (when [haptics]) and the falling two-note figure.
  Future<void> incorrect({required bool haptics});

  Future<void> dispose();
}

// ─── THE place to swap the sounds, the audio settings or the haptics ──────
//
// To retune the sounds, edit the constants in
// `tool/generate_feedback_sounds.dart`, re-run it, and rebuild: the file
// names below stay the same. To swap the audio package, rewrite
// [AudioAnswerFeedback]; nothing else imports `audioplayers`.

/// The two sound assets, as `AssetSource` paths (`assets/` is prefixed).
abstract final class FeedbackSounds {
  static const String correct = 'sounds/answer_correct.wav';
  static const String incorrect = 'sounds/answer_incorrect.wav';
}

/// The audio session for short UI sounds (research R-01). Android: the
/// system sonification stream, which silent and vibrate modes mute, with
/// no audio focus, so the user's music or podcast keeps playing. iOS:
/// `ambient`, which honours the silent switch and mixes with other audio.
///
/// Not `AudioContextConfig(respectSilence: true)`: on Android that maps to
/// the ringtone stream with audio focus `gain`, which pauses other audio.
final AudioContext _uiSoundContext = AudioContext(
  android: const AudioContextAndroid(
    usageType: AndroidUsageType.assistanceSonification,
    contentType: AndroidContentType.sonification,
    audioFocus: AndroidAudioFocus.none,
  ),
  iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
);

/// The answer haptics, per platform. Stronger since 2026-12-01: the first
/// set (`lightImpact`, `heavyImpact`) was barely noticeable on a Galaxy
/// S23, and Flutter's strongest built-in click after that still too weak.
///
/// - **Android**: a pattern played on the vibrator itself, through
///   MainActivity's `backsolve/haptics` channel, at full [strength]: one
///   [correctPulse] for correct, two [incorrectPulse]s for incorrect whose
///   starts are [doubleClickGap] apart, landing with the two notes of the
///   incorrect sound. Flutter's built-in calls end at Android's preset
///   clicks (`HapticFeedback.vibrate` = `LONG_PRESS`, the heavy click, is
///   the strongest), so they are only the fallback when the channel fails.
///   The vibrator follows Android's vibration intensity settings, not the
///   touch-feedback switch.
/// - **iOS**: the notification feedback Apple designs for outcomes,
///   success and error. Not [HapticFeedback.vibrate], which iOS plays as a
///   long system buzz.
///
/// To tune the strength on Android, change the three durations or
/// [strength] below and run the app again.
abstract final class AnswerHaptics {
  /// The one pulse of a correct answer on Android.
  static const Duration correctPulse = Duration(milliseconds: 35);

  /// Each of the two pulses of an incorrect answer on Android.
  static const Duration incorrectPulse = Duration(milliseconds: 45);

  /// From the start of the first incorrect pulse to the start of the
  /// second, on Android (and between the fallback's two clicks).
  static const Duration doubleClickGap = Duration(milliseconds: 120);

  /// The vibration strength on Android, 1–255 (255 = the motor's maximum).
  static const int strength = 255;

  /// MainActivity's channel; its `waveform` method plays a pattern once.
  static const MethodChannel channel = MethodChannel('backsolve/haptics');

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  static Future<void> correct() async {
    if (_ios) return HapticFeedback.successNotification();
    await _vibrate([Duration.zero, correctPulse], clicks: 1);
  }

  static Future<void> incorrect() async {
    if (_ios) return HapticFeedback.errorNotification();
    await _vibrate([
      Duration.zero,
      incorrectPulse,
      doubleClickGap - incorrectPulse,
      incorrectPulse,
    ], clicks: 2);
  }

  /// Plays [timings] (off, on, off, on…) at [strength] on Android, or
  /// falls back to [clicks] built-in heavy clicks when the channel fails.
  static Future<void> _vibrate(
    List<Duration> timings, {
    required int clicks,
  }) async {
    try {
      await channel.invokeMethod<bool>('waveform', {
        'timings': [for (final t in timings) t.inMilliseconds],
        'amplitudes': [
          for (var i = 0; i < timings.length; i++) i.isOdd ? strength : 0,
        ],
      });
      return;
    } on PlatformException {
      // Fall back below.
    } on MissingPluginException {
      // Fall back below.
    }
    for (var i = 0; i < clicks; i++) {
      if (i > 0) await Future<void>.delayed(doubleClickGap);
      await HapticFeedback.vibrate();
    }
  }
}

// ───────────────────────────────────────────────────────────────────────────

/// The real feedback: two preloaded low-latency players (Android
/// `SoundPool`) plus [AnswerHaptics].
///
/// Whether haptics run is the caller's call (the reduce-motion setting
/// comes from a `BuildContext`); the OS also drops them when system haptics
/// are off. Every platform error is caught: sound never breaks a session.
final class AudioAnswerFeedback implements AnswerFeedback {
  AudioPlayer? _correct;
  AudioPlayer? _incorrect;
  Future<void>? _ready;
  bool _disposed = false;

  @override
  Future<void> preload() => _ready ??= _load();

  Future<void> _load() async {
    _correct = await _player(FeedbackSounds.correct);
    _incorrect = await _player(FeedbackSounds.incorrect);
  }

  /// A player holding [asset], or `null` when the platform refuses.
  static Future<AudioPlayer?> _player(String asset) async {
    AudioPlayer? player;
    try {
      player = AudioPlayer();
      await player.setAudioContext(_uiSoundContext);
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(asset));
      return player;
    } catch (_) {
      await _quietly(() => player?.dispose());
      return null;
    }
  }

  @override
  Future<void> correct({required bool haptics}) async {
    if (haptics) unawaited(_quietly(AnswerHaptics.correct));
    await _play(() => _correct);
  }

  @override
  Future<void> incorrect({required bool haptics}) async {
    if (haptics) unawaited(_quietly(AnswerHaptics.incorrect));
    await _play(() => _incorrect);
  }

  /// Plays a sound from the start, even if it is still playing.
  Future<void> _play(AudioPlayer? Function() player) async {
    await preload();
    final p = player();
    if (p == null || _disposed) return;
    await _quietly(() async {
      await p.stop();
      await p.resume();
    });
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _quietly(() async => _ready);
    await _quietly(() async => _correct?.dispose());
    await _quietly(() async => _incorrect?.dispose());
  }

  static Future<void> _quietly(Future<void>? Function() action) async {
    try {
      await action();
    } catch (_) {
      // A missing plugin, a busy audio device or a haptics failure must
      // never surface in a session.
    }
  }
}
