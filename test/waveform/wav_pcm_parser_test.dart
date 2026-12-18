import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

/// Helper to build a valid binary WAV buffer with arbitrary bit depth,
/// channels, and optional metadata chunks (including odd-length padding).
Uint8List buildTestWav({
  required int bitsPerSample,
  required int audioFormat,
  int numChannels = 1,
  int sampleRate = 8000,
  int frameCount = 800,
  bool includeMetadataChunks = false,
}) {
  final bytesPerSample = bitsPerSample ~/ 8;
  final dataBytes = BytesBuilder();

  // First half quiet (5%), second half loud (95%) to verify amplitude contrast.
  for (var f = 0; f < frameCount; f++) {
    final amp = f < frameCount ~/ 2 ? 0.05 : 0.95;
    final sampleVal = amp * math.sin(2 * math.pi * 440 * f / sampleRate);

    for (var ch = 0; ch < numChannels; ch++) {
      final bd = ByteData(bytesPerSample);
      if (audioFormat == 3 && bitsPerSample == 32) {
        bd.setFloat32(0, sampleVal, Endian.little);
      } else if (bitsPerSample == 8) {
        bd.setUint8(0, (128 + sampleVal * 127).round().clamp(0, 255));
      } else if (bitsPerSample == 16) {
        bd.setInt16(
            0, (sampleVal * 32767).round().clamp(-32768, 32767), Endian.little);
      } else if (bitsPerSample == 24) {
        final v = (sampleVal * 8388607).round().clamp(-8388608, 8388607);
        bd.setUint8(0, v & 0xFF);
        bd.setUint8(1, (v >> 8) & 0xFF);
        bd.setUint8(2, (v >> 16) & 0xFF);
      } else if (bitsPerSample == 32) {
        bd.setInt32(0, (sampleVal * 2147483647).round(), Endian.little);
      }
      dataBytes.add(bd.buffer.asUint8List());
    }
  }

  final pcm = dataBytes.takeBytes();
  final chunks = BytesBuilder();

  // Optional JUNK chunk with odd payload (5 bytes -> requires 1 pad byte).
  if (includeMetadataChunks) {
    chunks.add('JUNK'.codeUnits);
    chunks.add(_u32(5));
    chunks.add([1, 2, 3, 4, 5, 0]); // 5 bytes + 1 padding byte
  }

  // fmt chunk
  chunks.add('fmt '.codeUnits);
  chunks.add(_u32(16));
  chunks.add(_u16(audioFormat));
  chunks.add(_u16(numChannels));
  chunks.add(_u32(sampleRate));
  chunks.add(_u32(sampleRate * numChannels * bytesPerSample));
  chunks.add(_u16(numChannels * bytesPerSample));
  chunks.add(_u16(bitsPerSample));

  // Optional LIST metadata chunk before data
  if (includeMetadataChunks) {
    chunks.add('LIST'.codeUnits);
    chunks.add(_u32(8));
    chunks.add('INFOxxxx'.codeUnits);
  }

  // data chunk
  chunks.add('data'.codeUnits);
  chunks.add(_u32(pcm.length));
  chunks.add(pcm);

  final body = chunks.takeBytes();
  final riff = BytesBuilder();
  riff.add('RIFF'.codeUnits);
  riff.add(_u32(4 + body.length));
  riff.add('WAVE'.codeUnits);
  riff.add(body);
  return riff.takeBytes();
}

Uint8List _u16(int v) =>
    (ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List();

Uint8List _u32(int v) =>
    (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List();

void main() {
  group('WavPcmParser', () {
    test('detects valid and invalid RIFF/WAVE headers', () {
      final valid = buildTestWav(bitsPerSample: 16, audioFormat: 1);
      expect(WavPcmParser.isWavHeader(valid), isTrue);
      expect(WavPcmParser.isWavHeader(Uint8List.fromList([1, 2, 3])), isFalse);
      expect(
        WavPcmParser.isWavHeader(Uint8List.fromList('ID3xxxxxxxxx'.codeUnits)),
        isFalse,
      );
    });

    for (final spec in [
      (label: '8-bit unsigned PCM', bits: 8, fmt: 1, ch: 1),
      (label: '16-bit signed PCM mono', bits: 16, fmt: 1, ch: 1),
      (label: '16-bit signed PCM stereo', bits: 16, fmt: 1, ch: 2),
      (label: '24-bit signed PCM stereo', bits: 24, fmt: 1, ch: 2),
      (label: '32-bit signed PCM', bits: 32, fmt: 1, ch: 1),
      (label: '32-bit IEEE Float', bits: 32, fmt: 3, ch: 2),
    ]) {
      test('parses ${spec.label} accurately with extra RIFF chunks', () {
        final wav = buildTestWav(
          bitsPerSample: spec.bits,
          audioFormat: spec.fmt,
          numChannels: spec.ch,
          includeMetadataChunks: true,
        );

        final samples = WavPcmParser.parse(wav, targetSamples: 32);
        expect(samples, isNotNull);
        expect(samples!.length, 32);
        for (final s in samples) {
          expect(s, inInclusiveRange(0.0, 1.0));
        }

        // Second half (loud) should have significantly higher average than first half (quiet).
        final quietAvg = samples.sublist(0, 12).reduce((a, b) => a + b) / 12;
        final loudAvg = samples.sublist(20, 32).reduce((a, b) => a + b) / 12;
        expect(loudAvg, greaterThan(quietAvg + 0.15));
      });
    }

    test('parseInIsolate produces identical normalized output', () async {
      final wav = buildTestWav(
        bitsPerSample: 16,
        audioFormat: 1,
        includeMetadataChunks: true,
      );
      final syncResult = WavPcmParser.parse(wav, targetSamples: 40);
      final asyncResult =
          await WavPcmParser.parseInIsolate(wav, targetSamples: 40);
      expect(asyncResult, equals(syncResult));
    });

    test('returns null for unsupported format or truncated data', () {
      expect(WavPcmParser.parse(Uint8List(10)), isNull);
      final unsupported = buildTestWav(bitsPerSample: 16, audioFormat: 7);
      expect(WavPcmParser.parse(unsupported), isNull);
    });
  });
}
