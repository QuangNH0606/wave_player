import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'waveform_resampler.dart';

/// Standards-compliant RIFF/WAVE PCM & IEEE-Float parser that extracts real
/// normalized amplitudes (`0.0..1.0`) from WAV byte buffers.
///
/// Properly walks RIFF sub-chunks (including `LIST`, `JUNK`, `bext`, `INFO`,
/// and word-aligned odd chunks) instead of assuming a fixed 44-byte header.
/// Supports:
/// - 8-bit unsigned PCM
/// - 16-bit signed little-endian PCM
/// - 24-bit signed little-endian PCM
/// - 32-bit signed little-endian PCM
/// - 32-bit IEEE floating-point PCM
/// - Mono, stereo, and multi-channel audio (mixed via RMS)
class WavPcmParser {
  const WavPcmParser._();

  /// Returns `true` if [bytes] starts with a valid `RIFF....WAVE` signature.
  static bool isWavHeader(Uint8List bytes) {
    if (bytes.length < 12) return false;
    return bytes[0] == 0x52 && // R
        bytes[1] == 0x49 && // I
        bytes[2] == 0x46 && // F
        bytes[3] == 0x46 && // F
        bytes[8] == 0x57 && // W
        bytes[9] == 0x41 && // A
        bytes[10] == 0x56 && // V
        bytes[11] == 0x45; // E
  }

  /// Parses [bytes] on a background isolate (falling back to synchronous
  /// execution on Web) and returns [targetSamples] normalized amplitudes.
  static Future<List<double>?> parseInIsolate(
    Uint8List bytes, {
    int targetSamples = 256,
  }) async {
    if (!isWavHeader(bytes) || targetSamples <= 0) return null;
    return compute(
      _parseWavTask,
      _WavParseRequest(bytes: bytes, targetSamples: targetSamples),
    );
  }

  /// Synchronously parses [bytes] and extracts [targetSamples] normalized
  /// amplitudes in `0.0..1.0`, or returns `null` if [bytes] is not a supported
  /// WAV file.
  static List<double>? parse(
    Uint8List bytes, {
    int targetSamples = 256,
  }) {
    if (!isWavHeader(bytes) || targetSamples <= 0) return null;

    final data = ByteData.sublistView(bytes);
    var offset = 12;

    int? audioFormat;
    int? numChannels;
    int? bitsPerSample;
    int? dataOffset;
    int? dataSize;

    while (offset + 8 <= bytes.length) {
      final chunkId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final chunkSize = data.getUint32(offset + 4, Endian.little);
      final chunkDataStart = offset + 8;

      if (chunkDataStart > bytes.length) break;

      if (chunkId == 'fmt ' &&
          chunkSize >= 16 &&
          chunkDataStart + 16 <= bytes.length) {
        var fmt = data.getUint16(chunkDataStart, Endian.little);
        numChannels = data.getUint16(chunkDataStart + 2, Endian.little);
        bitsPerSample = data.getUint16(chunkDataStart + 14, Endian.little);

        // Handle WAVE_FORMAT_EXTENSIBLE (0xFFFE) sub-format GUID.
        if (fmt == 0xFFFE &&
            chunkSize >= 40 &&
            chunkDataStart + 26 <= bytes.length) {
          fmt = data.getUint16(chunkDataStart + 24, Endian.little);
        }
        audioFormat = fmt;
      } else if (chunkId == 'data') {
        dataOffset = chunkDataStart;
        dataSize = math.min(chunkSize, bytes.length - chunkDataStart);
        break;
      }

      // RIFF chunks are padded to even byte boundaries.
      final paddedSize = chunkSize.isOdd ? chunkSize + 1 : chunkSize;
      final nextOffset = chunkDataStart + paddedSize;
      if (nextOffset <= offset) break;
      offset = nextOffset;
    }

    if (audioFormat == null ||
        numChannels == null ||
        bitsPerSample == null ||
        dataOffset == null ||
        dataSize == null ||
        numChannels <= 0 ||
        dataSize <= 0) {
      return null;
    }

    final isPcm = audioFormat == 1;
    final isFloat = audioFormat == 3 && bitsPerSample == 32;
    if (!isPcm && !isFloat) return null;

    final bytesPerSample = bitsPerSample ~/ 8;
    if (bytesPerSample != 1 &&
        bytesPerSample != 2 &&
        bytesPerSample != 3 &&
        bytesPerSample != 4) {
      return null;
    }

    final frameStride = bytesPerSample * numChannels;
    final totalFrames = dataSize ~/ frameStride;
    if (totalFrames <= 0) return null;

    final bucketCount = math.min(targetSamples, totalFrames);
    final rawAmplitudes = Float64List(bucketCount);
    final framesPerBucket = totalFrames / bucketCount;

    for (var bucket = 0; bucket < bucketCount; bucket++) {
      final startFrame = (bucket * framesPerBucket).floor();
      final endFrame = math.max(
        startFrame + 1,
        math.min(totalFrames, ((bucket + 1) * framesPerBucket).ceil()),
      );

      // Sub-sample very large buckets for fast O(1) bounded work per bucket.
      final frameCount = endFrame - startFrame;
      final stepFrames = math.max(1, frameCount ~/ 256);

      var sumSquares = 0.0;
      var sampleCount = 0;

      for (var frame = startFrame; frame < endFrame; frame += stepFrames) {
        final frameOffset = dataOffset + frame * frameStride;
        for (var ch = 0; ch < numChannels; ch++) {
          final sampleOffset = frameOffset + ch * bytesPerSample;
          if (sampleOffset + bytesPerSample > bytes.length) break;

          final sample = _readNormalizedSample(
            bytes,
            data,
            sampleOffset,
            bitsPerSample,
            isFloat: isFloat,
          );
          sumSquares += sample * sample;
          sampleCount++;
        }
      }

      if (sampleCount > 0) {
        final rms = math.sqrt(sumSquares / sampleCount);
        // Logarithmic perceptual curve (-60dB .. 0dB -> 0.0 .. 1.0)
        final db = 20.0 * math.log(rms + 0.0001) / math.ln10;
        rawAmplitudes[bucket] = ((db + 60.0) / 60.0).clamp(0.0, 1.0);
      }
    }

    final smoothed =
        WaveformResampler.smooth(rawAmplitudes, neighborWeight: 0.12);
    final normalized = WaveformResampler.normalize(smoothed, floor: 0.06);
    if (normalized.length == targetSamples) return normalized;
    return WaveformResampler.resample(normalized, targetSamples);
  }

  static double _readNormalizedSample(
    Uint8List bytes,
    ByteData data,
    int offset,
    int bitsPerSample, {
    required bool isFloat,
  }) {
    if (isFloat) {
      final v = data.getFloat32(offset, Endian.little);
      return v.isFinite ? v.clamp(-1.0, 1.0) : 0.0;
    }

    switch (bitsPerSample) {
      case 8:
        // 8-bit WAV PCM is unsigned [0..255] centered at 128.
        return (bytes[offset] - 128) / 128.0;
      case 16:
        return data.getInt16(offset, Endian.little) / 32768.0;
      case 24:
        var value = bytes[offset] |
            (bytes[offset + 1] << 8) |
            (bytes[offset + 2] << 16);
        // Subtract instead of OR-ing the sign bits: bitwise results are
        // unsigned 32-bit on the Web.
        if (value >= 0x800000) value -= 0x1000000;
        return value / 8388608.0;
      case 32:
        return data.getInt32(offset, Endian.little) / 2147483648.0;
      default:
        return 0.0;
    }
  }
}

class _WavParseRequest {
  const _WavParseRequest({
    required this.bytes,
    required this.targetSamples,
  });

  final Uint8List bytes;
  final int targetSamples;
}

List<double>? _parseWavTask(_WavParseRequest request) {
  return WavPcmParser.parse(
    request.bytes,
    targetSamples: request.targetSamples,
  );
}
