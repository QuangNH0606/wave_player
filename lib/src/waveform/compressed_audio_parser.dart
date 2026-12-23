import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'compressed/aac_energy.dart';
import 'compressed/energy_source.dart';
import 'compressed/mp3_energy.dart';
import 'compressed/mp4_aac.dart';
import 'waveform_shaping.dart';

/// Pure-Dart parser that extracts real normalized amplitudes (`0.0..1.0`) from
/// MP3 and AAC audio without a native decoder.
///
/// Reads the loudness from the compressed spectrum instead of decoding the
/// audio to samples, which is many times faster and closely matches the
/// waveform of the decoded audio. Supports:
/// - MP3: MPEG-1, MPEG-2 and MPEG-2.5 Layer III, constant and variable bit rate
/// - AAC-LC and the AAC-LC core of HE-AAC, in ADTS (`.aac`) or MP4 (`.m4a`,
///   `.mp4`) files
///
/// Fragmented MP4 files and protected tracks are not supported.
class CompressedAudioParser {
  const CompressedAudioParser._();

  /// Whether [bytes], the start of a file, may be a supported format.
  ///
  /// Only a hint: a file with an ID3 tag or in an MP4 container can still turn
  /// out to hold unsupported audio.
  static bool looksSupported(Uint8List bytes) {
    if (bytes.length < 8) return false;
    return _hasId3Tag(bytes) || _isMp4(bytes) || _isSyncWord(bytes);
  }

  /// Parses [bytes] on a background isolate (synchronously on Web) and returns
  /// [targetSamples] normalized amplitudes, or `null` if [bytes] is not a
  /// supported file.
  static Future<List<double>?> parseInIsolate(
    Uint8List bytes, {
    int targetSamples = 256,
  }) async {
    if (!looksSupported(bytes) || targetSamples <= 0) return null;
    return compute(_parseTask, (bytes, targetSamples));
  }

  /// Synchronously parses [bytes] and returns [targetSamples] normalized
  /// amplitudes in `0.0..1.0`, or `null` if [bytes] is not a supported file.
  static List<double>? parse(Uint8List bytes, {int targetSamples = 256}) {
    if (targetSamples <= 0 || !looksSupported(bytes)) return null;
    final source = _open(bytes);
    if (source == null) return null;
    final levels = measureEnergy(source, targetSamples);
    if (levels == null) return null;
    for (var i = 0; i < levels.length; i++) {
      levels[i] = math.sqrt(levels[i]);
    }
    return shapeWaveform(levels, targetSamples);
  }

  static EnergySource? _open(Uint8List bytes) {
    if (_isMp4(bytes)) return openMp4Aac(bytes);
    var start = 0;
    while (start + 10 <= bytes.length && _hasId3Tag(bytes, start)) {
      final size = (bytes[start + 6] & 127) << 21 |
          (bytes[start + 7] & 127) << 14 |
          (bytes[start + 8] & 127) << 7 |
          (bytes[start + 9] & 127);
      final hasFooter = bytes[start + 5] & 16 != 0;
      start += size + (hasFooter ? 20 : 10);
    }
    return Mp3EnergyReader.open(bytes, start) ??
        AacEnergyReader.openAdts(bytes, start);
  }

  static bool _isMp4(Uint8List bytes) =>
      bytes[4] == 0x66 && // f
      bytes[5] == 0x74 && // t
      bytes[6] == 0x79 && // y
      bytes[7] == 0x70; // p

  static bool _hasId3Tag(Uint8List bytes, [int start = 0]) =>
      bytes[start] == 0x49 && // I
      bytes[start + 1] == 0x44 && // D
      bytes[start + 2] == 0x33; // 3

  static bool _isSyncWord(Uint8List bytes) =>
      bytes[0] == 0xFF && bytes[1] & 0xE0 == 0xE0;
}

List<double>? _parseTask((Uint8List, int) request) =>
    CompressedAudioParser.parse(request.$1, targetSamples: request.$2);
