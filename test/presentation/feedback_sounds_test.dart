import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:backsolve/presentation/feedback/answer_feedback.dart';
import 'package:flutter_test/flutter_test.dart';

/// The "short and soft" brief for the two generated feedback sounds
/// (research R-02, FR-018): RIFF/PCM, mono, 44.1 kHz, 16-bit, at most
/// 300 ms long and peaking below −10 dBFS. Retuning
/// `tool/generate_feedback_sounds.dart` must keep them inside it.
void main() {
  for (final asset in [FeedbackSounds.correct, FeedbackSounds.incorrect]) {
    test(asset, () {
      final file = File('assets/$asset');
      expect(file.existsSync(), isTrue, reason: '${file.path} is missing');
      final wav = _Wav.parse(file.readAsBytesSync());

      expect(wav.audioFormat, 1, reason: 'PCM');
      expect(wav.channels, 1, reason: 'mono');
      expect(wav.sampleRate, 44100);
      expect(wav.bitsPerSample, 16);
      expect(wav.samples, isNotEmpty);

      final duration = wav.samples.length / wav.sampleRate;
      expect(duration, lessThanOrEqualTo(0.300), reason: '${duration}s');

      final peak = wav.samples.map((s) => s.abs()).reduce(max);
      final peakDbfs = 20 * log(peak / 32768) / ln10;
      expect(peakDbfs, lessThan(-10), reason: 'peak $peakDbfs dBFS');
    });
  }
}

/// The fields of a 16-bit PCM WAV that the brief pins.
class _Wav {
  _Wav({
    required this.audioFormat,
    required this.channels,
    required this.sampleRate,
    required this.bitsPerSample,
    required this.samples,
  });

  final int audioFormat;
  final int channels;
  final int sampleRate;
  final int bitsPerSample;

  /// Signed 16-bit samples (channel 0 only if there were more).
  final List<int> samples;

  /// Walks the RIFF chunks; throws a [FormatException] on anything that is
  /// not a WAVE file with a `fmt ` and a `data` chunk.
  static _Wav parse(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    String tag(int at) => String.fromCharCodes(bytes.sublist(at, at + 4));
    if (tag(0) != 'RIFF' || tag(8) != 'WAVE') {
      throw const FormatException('not a RIFF/WAVE file');
    }
    int? format, channels, rate, bits;
    List<int>? samples;
    var at = 12;
    while (at + 8 <= bytes.length) {
      final id = tag(at);
      final size = data.getUint32(at + 4, Endian.little);
      final body = at + 8;
      if (id == 'fmt ') {
        format = data.getUint16(body, Endian.little);
        channels = data.getUint16(body + 2, Endian.little);
        rate = data.getUint32(body + 4, Endian.little);
        bits = data.getUint16(body + 14, Endian.little);
      } else if (id == 'data') {
        final frameBytes = (channels ?? 1) * 2;
        samples = [
          for (var i = body; i + 1 < body + size; i += frameBytes)
            data.getInt16(i, Endian.little),
        ];
      }
      at = body + size + (size.isOdd ? 1 : 0);
    }
    if (format == null || samples == null) {
      throw const FormatException('missing fmt or data chunk');
    }
    return _Wav(
      audioFormat: format,
      channels: channels!,
      sampleRate: rate!,
      bitsPerSample: bits!,
      samples: samples,
    );
  }
}
