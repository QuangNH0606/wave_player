import 'dart:math' as math;

import '../core/wave_audio_source.dart';
import 'waveform_extractor.dart';
import 'waveform_resampler.dart';

/// Fast, deterministic synthetic fallback [WaveformExtractor].
///
/// Generates a graceful, sculpted normalized waveform (`0.0..1.0`) modeled
/// after real musical phrases — flowing arches, gentle valleys, crisp melodic
/// crests, and soft tapered endpoints — seeded deterministically from
/// [WaveAudioSource.cacheKey] via FNV-1a.
class DeterministicWaveformExtractor implements WaveformExtractor {
  /// Creates a [DeterministicWaveformExtractor].
  const DeterministicWaveformExtractor();

  @override
  Future<List<double>> extract(
    WaveAudioSource source, {
    int targetSamples = CompositeWaveformExtractor.defaultSampleCount,
  }) async {
    return generate(source.cacheKey, targetSamples: targetSamples);
  }

  /// Synchronously generates [targetSamples] graceful deterministic normalized
  /// amplitudes (`0.0..1.0`) from [seedKey].
  static List<double> generate(
    String seedKey, {
    int targetSamples = CompositeWaveformExtractor.defaultSampleCount,
  }) {
    if (targetSamples <= 0) return const [];

    final seed = _fnv1a32(seedKey);
    final rng = math.Random(seed);

    // Sculpt 4–5 harmonious musical swells with natural quiet valleys between them.
    final phraseCount = 4 + rng.nextInt(2);
    final centers = List<double>.generate(
      phraseCount,
      (i) => ((i + 0.52) / phraseCount) + (rng.nextDouble() - 0.5) * 0.06,
    );
    final widths = List<double>.generate(
      phraseCount,
      (_) => 0.075 + rng.nextDouble() * 0.065,
    );
    final gains = List<double>.generate(
      phraseCount,
      (i) => (i == 1 || i == phraseCount - 2)
          ? 0.85 + rng.nextDouble() * 0.15
          : 0.55 + rng.nextDouble() * 0.35,
    );

    final phaseA = rng.nextDouble() * math.pi * 2;
    final phaseB = rng.nextDouble() * math.pi * 2;
    final raw = List<double>.filled(targetSamples, 0.0);

    for (var i = 0; i < targetSamples; i++) {
      final t = targetSamples > 1 ? i / (targetSamples - 1) : 0.5;

      // Flowing macro phrase swells.
      var swell = 0.10;
      for (var p = 0; p < phraseCount; p++) {
        final d = (t - centers[p]) / widths[p];
        final bell = gains[p] * math.exp(-0.5 * d * d);
        if (bell > swell) swell = bell;
      }

      // Harmonic melodic undulation (smooth musical rhythm instead of harsh static noise).
      final groove = 0.62 +
          0.24 * math.sin(t * math.pi * 16.0 + phaseA) +
          0.14 * math.sin(t * math.pi * 34.0 + phaseB);
      final micro = 0.84 + 0.32 * rng.nextDouble();

      // Graceful cosine taper at start and end so endpoints feel sculpted.
      final edge = math.sin(t * math.pi).clamp(0.0, 1.0);
      final taper = 0.14 + 0.86 * math.pow(edge, 0.38).toDouble();

      final combined = (swell * groove * micro * taper).clamp(0.0, 1.0);
      raw[i] = math.pow(combined, 1.25).toDouble();
    }

    // Two gentle smoothing passes keep neighboring bars flowing harmoniously
    // while preserving crisp peaks.
    final pass1 = WaveformResampler.smooth(raw, neighborWeight: 0.18);
    final pass2 = WaveformResampler.smooth(pass1, neighborWeight: 0.12);
    return List<double>.unmodifiable(
      WaveformResampler.normalize(pass2, floor: 0.06),
    );
  }

  static int _fnv1a32(String input) {
    var hash = 0x811C9DC5;
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }
}
