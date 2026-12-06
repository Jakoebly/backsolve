/// Generates the two answer-feedback sounds in `assets/sounds/` as 16-bit
/// PCM mono WAVs at 44.1 kHz (specs/003-question-answering research R-02):
///
/// - `answer_correct.wav`: a soft rising fifth, E5 then B5
/// - `answer_incorrect.wav`: two soft low notes falling a minor third, G4
///   then E4 (since 2026-12-01; the first version, one tone gliding from G4
///   to E4, sounded odd on the device)
///
/// Every tone parameter sits in the constant block below. To retune after a
/// device listen, edit a number and re-run from the repo root:
///
///     dart run tool/generate_feedback_sounds.dart
///
/// then rebuild the app and run `flutter test test/presentation/feedback_sounds_test.dart`.
///
/// Uses `dart:io` and `dart:typed_data` only, so it adds no dependency.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

// ── Tone parameters ─────────────────────────────────────────────────────────

/// Output sample rate in Hz.
const sampleRate = 44100;

/// Correct: first note, E5.
const correctNote1Hz = 659.3;

/// Correct: second note, B5, a fifth above the first.
const correctNote2Hz = 987.8;

/// Correct: the second note starts this long after the first.
const correctNote2DelayMs = 70;

/// Correct: linear attack of each note.
const correctAttackMs = 5;

/// Correct: exponential decay time constant τ of each note.
const correctDecayMs = 60;

/// Correct: second-harmonic level relative to the fundamental (presence on
/// phone speakers).
const correctHarmonic = 0.10;

/// Correct: total length.
const correctLengthMs = 250;

/// Correct: peak level in dBFS.
const correctPeakDbfs = -12.0;

/// Incorrect: first note, G4.
const incorrectNote1Hz = 392.0;

/// Incorrect: second note, E4, a minor third below; an octave under the
/// correct chime's first note.
const incorrectNote2Hz = 329.6;

/// Incorrect: the second note starts this long after the first. The same
/// as the Android double click's gap (`AnswerHaptics.doubleClickGap`), so
/// each note lands with a click.
const incorrectNote2DelayMs = 120;

/// Incorrect: the second note's level relative to the first.
const incorrectNote2Level = 0.9;

/// Incorrect: linear attack of each note.
const incorrectAttackMs = 4;

/// Incorrect: exponential decay time constant τ of the first note.
const incorrectNote1DecayMs = 55;

/// Incorrect: decay τ of the second note, which rings a little longer so
/// the figure comes to rest.
const incorrectNote2DecayMs = 75;

/// Incorrect: second- and third-harmonic levels relative to the
/// fundamental. Phone speakers barely reproduce a pure tone this low; the
/// harmonics carry its pitch and give it a soft, wooden colour.
const incorrectHarmonic2 = 0.35;
const incorrectHarmonic3 = 0.12;

/// Incorrect: total length.
const incorrectLengthMs = 300;

/// Incorrect: peak level in dBFS.
const incorrectPeakDbfs = -12.0;

/// A short linear fade at the very end of both files, so the cut-off of the
/// decay tail never clicks.
const tailFadeMs = 10;

// ── Generator ───────────────────────────────────────────────────────────────

void main() {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Run this from the repo root (no pubspec.yaml here).');
    exitCode = 1;
    return;
  }
  final dir = Directory('assets/sounds')..createSync(recursive: true);

  _write('${dir.path}/answer_correct.wav', _correct());
  _write('${dir.path}/answer_incorrect.wav', _incorrect());
}

/// Two decaying notes, the second starting [correctNote2DelayMs] later.
Float64List _correct() {
  final samples = Float64List(_samplesFor(correctLengthMs));
  final delay = _samplesFor(correctNote2DelayMs);
  for (var i = 0; i < samples.length; i++) {
    samples[i] = _note(i, correctNote1Hz);
    if (i >= delay) samples[i] += _note(i - delay, correctNote2Hz);
  }
  return _finish(samples, correctPeakDbfs);
}

/// One note of the correct chime, [i] samples after its own start.
double _note(int i, double hz) {
  final t = i / sampleRate;
  final phase = 2 * math.pi * hz * t;
  final tone = math.sin(phase) + correctHarmonic * math.sin(2 * phase);
  return tone * _envelope(t, correctAttackMs, correctDecayMs);
}

/// Two decaying low notes, the second starting [incorrectNote2DelayMs]
/// later and a minor third lower.
Float64List _incorrect() {
  final samples = Float64List(_samplesFor(incorrectLengthMs));
  final delay = _samplesFor(incorrectNote2DelayMs);
  for (var i = 0; i < samples.length; i++) {
    samples[i] = _lowNote(i, incorrectNote1Hz, incorrectNote1DecayMs);
    if (i >= delay) {
      samples[i] +=
          incorrectNote2Level *
          _lowNote(i - delay, incorrectNote2Hz, incorrectNote2DecayMs);
    }
  }
  return _finish(samples, incorrectPeakDbfs);
}

/// One note of the incorrect figure, [i] samples after its own start.
double _lowNote(int i, double hz, int decayMs) {
  final t = i / sampleRate;
  final phase = 2 * math.pi * hz * t;
  final tone =
      math.sin(phase) +
      incorrectHarmonic2 * math.sin(2 * phase) +
      incorrectHarmonic3 * math.sin(3 * phase);
  return tone * _envelope(t, incorrectAttackMs, decayMs);
}

/// A linear attack over [attackMs], then exponential decay with τ = [decayMs]
/// measured from the end of the attack.
double _envelope(double t, int attackMs, int decayMs) {
  final attack = attackMs / 1000;
  if (t < attack) return t / attack;
  return math.exp(-(t - attack) / (decayMs / 1000));
}

/// Applies the tail fade and scales the peak to [peakDbfs].
Float64List _finish(Float64List samples, double peakDbfs) {
  final fade = _samplesFor(tailFadeMs);
  for (var k = 0; k < fade; k++) {
    samples[samples.length - 1 - k] *= k / fade;
  }
  var peak = 0.0;
  for (final s in samples) {
    peak = math.max(peak, s.abs());
  }
  final gain = math.pow(10, peakDbfs / 20) / peak;
  for (var i = 0; i < samples.length; i++) {
    samples[i] *= gain;
  }
  return samples;
}

int _samplesFor(int ms) => (sampleRate * ms / 1000).round();

/// Writes [samples] (−1…1) as a canonical 44-byte-header PCM WAV.
void _write(String path, Float64List samples) {
  const bytesPerSample = 2;
  final dataSize = samples.length * bytesPerSample;
  final bytes = ByteData(44 + dataSize);
  void ascii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      bytes.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  bytes.setUint32(4, 36 + dataSize, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little); // fmt chunk size
  bytes.setUint16(20, 1, Endian.little); // PCM
  bytes.setUint16(22, 1, Endian.little); // mono
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * bytesPerSample, Endian.little); // byte rate
  bytes.setUint16(32, bytesPerSample, Endian.little); // block align
  bytes.setUint16(34, 16, Endian.little); // bits per sample
  ascii(36, 'data');
  bytes.setUint32(40, dataSize, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final value = (samples[i] * 32767).round().clamp(-32768, 32767);
    bytes.setInt16(44 + i * bytesPerSample, value, Endian.little);
  }

  File(path).writeAsBytesSync(bytes.buffer.asUint8List());
  stdout.writeln(
    'Wrote $path (${samples.length * 1000 ~/ sampleRate} ms, '
    '${44 + dataSize} bytes)',
  );
}
