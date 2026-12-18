import 'dart:math' as math;

/// Aggregation strategy used when downsampling waveform data into fewer bars.
enum WaveformResampleMode {
  /// Selects the maximum peak value in each bucket (crisp, dynamic look).
  peak,

  /// Computes the root-mean-square energy in each bucket (smoother look).
  rms,
}

/// Fast `O(N)` utilities for resampling, smoothing, and normalizing waveform
/// amplitude arrays in the `0.0..1.0` range.
class WaveformResampler {
  const WaveformResampler._();

  /// Resamples [samples] (normalized `0.0..1.0`) to exactly [targetCount] bars.
  ///
  /// - When downsampling (`samples.length > targetCount`), aggregates fractional
  ///   buckets using [mode] so no trailing samples are lost.
  /// - When upsampling (`samples.length < targetCount`), applies linear
  ///   interpolation for smooth transitions.
  static List<double> resample(
    List<double> samples,
    int targetCount, {
    WaveformResampleMode mode = WaveformResampleMode.peak,
  }) {
    if (samples.isEmpty || targetCount <= 0) {
      return const [];
    }

    if (targetCount == 1) {
      var peak = 0.0;
      for (final s in samples) {
        final clamped = s.isFinite ? s.clamp(0.0, 1.0) : 0.0;
        if (clamped > peak) peak = clamped;
      }
      return [peak];
    }

    if (samples.length == targetCount) {
      return List<double>.generate(
        targetCount,
        (i) {
          final v = samples[i];
          return v.isFinite ? v.clamp(0.0, 1.0) : 0.0;
        },
        growable: false,
      );
    }

    if (samples.length > targetCount) {
      return _downsample(samples, targetCount, mode);
    }

    return _upsample(samples, targetCount);
  }

  static List<double> _downsample(
    List<double> samples,
    int targetCount,
    WaveformResampleMode mode,
  ) {
    final result = List<double>.filled(targetCount, 0.0);
    final bucketSize = samples.length / targetCount;

    for (var i = 0; i < targetCount; i++) {
      final start = (i * bucketSize).floor();
      final end = math.max(
        start + 1,
        math.min(samples.length, ((i + 1) * bucketSize).ceil()),
      );

      if (mode == WaveformResampleMode.peak) {
        var maxVal = 0.0;
        for (var j = start; j < end; j++) {
          final v = samples[j];
          final safe = v.isFinite ? v.clamp(0.0, 1.0) : 0.0;
          if (safe > maxVal) maxVal = safe;
        }
        result[i] = maxVal;
      } else {
        var sumSq = 0.0;
        final count = end - start;
        for (var j = start; j < end; j++) {
          final v = samples[j];
          final safe = v.isFinite ? v.clamp(0.0, 1.0) : 0.0;
          sumSq += safe * safe;
        }
        result[i] = count > 0 ? math.sqrt(sumSq / count).clamp(0.0, 1.0) : 0.0;
      }
    }

    return result;
  }

  static List<double> _upsample(List<double> samples, int targetCount) {
    if (samples.length == 1) {
      final v = samples[0];
      final safe = v.isFinite ? v.clamp(0.0, 1.0) : 0.0;
      return List<double>.filled(targetCount, safe);
    }

    final result = List<double>.filled(targetCount, 0.0);
    final scale = (samples.length - 1) / (targetCount - 1);

    for (var i = 0; i < targetCount; i++) {
      final pos = i * scale;
      final low = pos.floor();
      final high = math.min(samples.length - 1, low + 1);
      final frac = pos - low;
      final a = samples[low].isFinite ? samples[low].clamp(0.0, 1.0) : 0.0;
      final b = samples[high].isFinite ? samples[high].clamp(0.0, 1.0) : 0.0;
      result[i] = (a + (b - a) * frac).clamp(0.0, 1.0);
    }

    return result;
  }

  /// Applies peak-preserving 3-tap smoothing to [samples].
  static List<double> smooth(
    List<double> samples, {
    double neighborWeight = 0.15,
  }) {
    if (samples.length < 3) return List<double>.from(samples);

    final w = neighborWeight.clamp(0.0, 0.4);
    final centerWeight = 1.0 - (2.0 * w);
    final out = List<double>.filled(samples.length, 0.0);
    out[0] = samples[0].clamp(0.0, 1.0);
    out[samples.length - 1] = samples[samples.length - 1].clamp(0.0, 1.0);

    for (var i = 1; i < samples.length - 1; i++) {
      out[i] =
          (samples[i - 1] * w + samples[i] * centerWeight + samples[i + 1] * w)
              .clamp(0.0, 1.0);
    }

    return out;
  }

  /// Normalizes [samples] into `[floor, 1.0]` relative to the peak amplitude.
  ///
  /// Completely silent tracks (all zeros) remain filled with [floor].
  static List<double> normalize(
    List<double> samples, {
    double floor = 0.05,
  }) {
    if (samples.isEmpty) return const [];
    final safeFloor = floor.clamp(0.0, 1.0);

    var maxVal = 0.0;
    for (final s in samples) {
      if (s.isFinite && s > maxVal) maxVal = s;
    }

    if (maxVal <= 0.0) {
      return List<double>.filled(samples.length, safeFloor);
    }

    final span = 1.0 - safeFloor;
    return List<double>.generate(
      samples.length,
      (i) {
        final raw = samples[i].isFinite ? math.max(0.0, samples[i]) : 0.0;
        final ratio = (raw / maxVal).clamp(0.0, 1.0);
        return (safeFloor + ratio * span).clamp(0.0, 1.0);
      },
      growable: false,
    );
  }
}
