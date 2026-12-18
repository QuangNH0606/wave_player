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

  web.AudioContext? audioContext;
  try {
    audioContext = web.AudioContext();
    // Create an owned copy so decodeAudioData can detach the ArrayBuffer safely.
    final copy = Uint8List.fromList(bytes);
    final decoded = await audioContext.decodeAudioData(copy.buffer.toJS).toDart;

    final channelCount = decoded.numberOfChannels;
    final length = decoded.length;
    if (channelCount <= 0 || length <= 0) return null;

    final channels = <Float32List>[
      for (var c = 0; c < channelCount; c++) decoded.getChannelData(c).toDart,
    ];

    final bucketCount = math.min(targetSamples, length);
    final raw = List<double>.filled(bucketCount, 0.0);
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
  } finally {
    if (audioContext != null) {
      try {
        await audioContext.close().toDart;
      } catch (_) {
        // Ignore close errors if browser context already closed.
      }
    }
  }
}
