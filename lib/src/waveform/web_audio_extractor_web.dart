import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'waveform_resampler.dart';

/// Decodes encoded audio [bytes] via the browser Web Audio API.
Future<List<double>?> decodeWithWebAudio(
  Uint8List bytes, {
  required int targetSamples,
}) async {
  if (bytes.isEmpty || targetSamples <= 0) return null;

  try {
    // `decodeAudioData` detaches its buffer, so hand it an owned copy.
    final copy = Uint8List.fromList(bytes);
    final decoded =
        await _createDecodeContext().decodeAudioData(copy.buffer.toJS).toDart;

    final channelCount = decoded.numberOfChannels;
    final length = decoded.length;
    if (channelCount <= 0 || length <= 0) return null;

    final channels = <Float32List>[
      for (var c = 0; c < channelCount; c++) decoded.getChannelData(c).toDart,
    ];

    final bucketCount = math.min(targetSamples, length);
    final raw = Float64List(bucketCount);
    final framesPerBucket = length / bucketCount;

    for (var b = 0; b < bucketCount; b++) {
      final start = (b * framesPerBucket).floor();
      final end = math.max(
        start + 1,
        math.min(length, ((b + 1) * framesPerBucket).ceil()),
      );
      final step = math.max(1, (end - start) ~/ 256);

      var sumSq = 0.0;
      var count = 0;
      for (var i = start; i < end; i += step) {
        for (var c = 0; c < channels.length; c++) {
          final sample = channels[c][i];
          sumSq += sample * sample;
          count++;
        }
      }

      if (count > 0) {
        final rms = math.sqrt(sumSq / count);
        final db = 20.0 * math.log(rms + 0.0001) / math.ln10;
        raw[b] = ((db + 60.0) / 60.0).clamp(0.0, 1.0);
      }
    }

    final smoothed = WaveformResampler.smooth(raw, neighborWeight: 0.12);
    final normalized = WaveformResampler.normalize(smoothed, floor: 0.06);
    if (normalized.length == targetSamples) return normalized;
    return WaveformResampler.resample(normalized, targetSamples);
  } catch (_) {
    return null;
  }
}

/// Creates a context that decodes to a low sample rate.
///
/// Decoded PCM is 32-bit float per sample, so 8 kHz takes about a sixth of the
/// memory of 48 kHz while keeping enough detail for amplitude peaks. An offline
/// context also does not open an audio device or count against browser limits
/// on live contexts.
web.BaseAudioContext _createDecodeContext() {
  try {
    return web.OfflineAudioContext(1.toJS, 1, 8000);
  } catch (_) {
    // Some older browsers only accept common hardware rates.
    return web.OfflineAudioContext(1.toJS, 1, 44100);
  }
}
