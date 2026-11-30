import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Sound and haptics after an answer is judged (FR-018, research R-01,
/// R-12). Screens and tests depend only on this interface; tests use a
/// recording fake, since platform plugins cannot run in widget tests.
abstract interface class AnswerFeedback {
  /// Readies both sounds so the first one plays without delay.
  Future<void> preload();

  /// A light haptic tick (when [haptics]) and the rising chime.
  Future<void> correct({required bool haptics});

  /// A heavier double haptic (when [haptics]) and the low blip.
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

/// The pause between the two heavy impacts of an incorrect answer.
const Duration _doubleImpactGap = Duration(milliseconds: 100);

// ───────────────────────────────────────────────────────────────────────────

/// The real feedback: two preloaded low-latency players (Android
/// `SoundPool`) plus Flutter's built-in [HapticFeedback].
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
    if (haptics) unawaited(_quietly(HapticFeedback.lightImpact));
    await _play(() => _correct);
  }

  @override
  Future<void> incorrect({required bool haptics}) async {
    final sound = _play(() => _incorrect);
    if (haptics) {
      await _quietly(HapticFeedback.heavyImpact);
      await Future<void>.delayed(_doubleImpactGap);
      await _quietly(HapticFeedback.heavyImpact);
    }
    await sound;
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
