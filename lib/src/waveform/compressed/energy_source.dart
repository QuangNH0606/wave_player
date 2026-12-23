import 'dart:math' as math;
import 'dart:typed_data';

/// Compressed audio whose loudness can be measured frame by frame.
abstract interface class EnergySource {
  /// Number of frames that can be passed to [energiesOf].
  int get frameCount;

  /// Number of equally long blocks each frame is divided into.
  int get blocksPerFrame;

  /// Position of the first audible sample, in blocks. Encoders add a short
  /// silence before and after the actual audio.
  double get firstBlock;

  /// Position after the last audible sample, in blocks.
  double get endBlock;

  /// Mean energy per sample of each block in [frame], where a full-scale square
  /// wave is one. Returns `null` if the frame is damaged.
  List<double>? energiesOf(int frame);
}

/// Mean energies of at most [count] equally long parts of [source], or `null`
/// if too much of it is damaged.
///
/// Reads at most [framesPerPart] frames of each part, so the work does not grow
/// with the duration of long recordings.
Float64List? measureEnergy(
  EnergySource source,
  int count, {
  int framesPerPart = 8,
}) {
  final perFrame = source.blocksPerFrame;
  final start = source.firstBlock;
  final end = math.min(source.endBlock, source.frameCount * perFrame + 0.0);
  if (count <= 0 || end - start < 1) return null;

  final parts = math.min(count, (end - start).floor());
  final width = (end - start) / parts;
  final result = Float64List(parts);
  var measured = 0;
  var damaged = 0;
  var lastFrame = -1;
  List<double>? energies;
  for (var part = 0; part < parts; part++) {
    final from = start + part * width;
    final to = from + width;
    final firstFrame = from ~/ perFrame;
    final endFrame = math.min((to / perFrame).ceil(), source.frameCount);
    final step = math.max(1.0, (endFrame - firstFrame) / framesPerPart);
    var energy = 0.0;
    var weight = 0.0;
    for (var f = firstFrame + 0.0; f < endFrame; f += step) {
      final frame = f.floor();
      if (frame != lastFrame) {
        lastFrame = frame;
        energies = source.energiesOf(frame);
        energies == null ? damaged++ : measured++;
      }
      if (energies == null) continue;
      for (var b = 0; b < perFrame; b++) {
        final block = frame * perFrame + b;
        final overlap = math.min(to, block + 1.0) - math.max(from, block + 0.0);
        if (overlap <= 0) continue;
        energy += energies[b] * overlap;
        weight += overlap;
      }
    }
    result[part] = weight > 0
        ? energy / weight
        : part > 0
            ? result[part - 1]
            : 0;
  }
  return damaged > measured ? null : result;
}
