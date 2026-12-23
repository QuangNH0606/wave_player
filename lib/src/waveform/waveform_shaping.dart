import 'dart:math' as math;
import 'dart:typed_data';

import 'waveform_resampler.dart';

/// Quieter recordings than this (-60 dB) count as silence.
const double _silence = 0.001;

/// Slightly lifts quiet passages compared to a linear scale.
const double _exponent = 0.8;

/// Share of the level a track rarely falls below that is left out, so that
/// evenly loud music does not turn into a solid block.
const double _contrast = 0.5;

/// Turns RMS amplitudes into the final waveform of [targetSamples] values in
/// `0.0..1.0`. Every decoder uses it, so the same audio always looks alike.
///
/// Levels are relative to the loudest part, so the volume of a recording does
/// not matter. Louder parts are always drawn higher, and a steady tone stays
/// flat.
List<double> shapeWaveform(Float64List rms, int targetSamples) {
  final peak = rms.fold(0.0, math.max);
  final levels = Float64List(rms.length);
  if (peak >= _silence) {
    for (var i = 0; i < rms.length; i++) {
      levels[i] = math.pow(rms[i] / peak, _exponent).toDouble();
    }
    final sorted = Float64List.fromList(levels)..sort();
    final base = _contrast * sorted[(sorted.length - 1) ~/ 10];
    for (var i = 0; i < levels.length; i++) {
      levels[i] = math.max(0, (levels[i] - base) / (1 - base));
    }
  }
  final smoothed = WaveformResampler.smooth(levels, neighborWeight: 0.12);
  final normalized = WaveformResampler.normalize(smoothed, floor: 0.06);
  if (normalized.length == targetSamples) return normalized;
  return WaveformResampler.resample(normalized, targetSamples);
}
