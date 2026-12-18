import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

void main() {
  group('WaveformResampler', () {
    test('handles empty input and non-positive targetCount', () {
      expect(WaveformResampler.resample(const [], 10), isEmpty);
      expect(WaveformResampler.resample(const [0.5, 0.8], 0), isEmpty);
      expect(WaveformResampler.resample(const [0.5, 0.8], -5), isEmpty);
    });

    test('downsamples with peak and rms modes preserving range', () {
      final source = [0.1, 0.9, 0.2, 0.4, 0.8, 0.2, 0.3, 0.7];
      final peak = WaveformResampler.resample(
        source,
        4,
        mode: WaveformResampleMode.peak,
      );
      final rms = WaveformResampler.resample(
        source,
        4,
        mode: WaveformResampleMode.rms,
      );

      expect(peak, equals([0.9, 0.4, 0.8, 0.7]));
      expect(rms.length, 4);
      expect(rms[0], lessThan(peak[0]));
    });

    test('upsamples smoothly with linear interpolation', () {
      final out = WaveformResampler.resample(const [0.0, 1.0], 5);
      expect(out, equals([0.0, 0.25, 0.5, 0.75, 1.0]));
    });

    test('sanitizes NaN, Infinity, and out-of-range values', () {
      final out = WaveformResampler.resample(
        const [double.nan, double.infinity, -0.5, 1.8],
        4,
      );
      expect(out, equals([0.0, 0.0, 0.0, 1.0]));
    });

    test('normalize handles silent tracks and dynamic range', () {
      expect(
        WaveformResampler.normalize(const [0.0, 0.0, 0.0], floor: 0.1),
        equals([0.1, 0.1, 0.1]),
      );
      final normalized =
          WaveformResampler.normalize(const [0.0, 0.25, 0.5], floor: 0.0);
      expect(normalized, equals([0.0, 0.5, 1.0]));
    });
  });

  group('WaveformCache', () {
    test('enforces LRU eviction order on get()', () {
      final cache = WaveformCache(maxEntries: 2);
      cache.put('a', [0.1, 0.2]);
      cache.put('b', [0.3, 0.4]);

      // Touch 'a' so 'b' becomes least-recently used.
      expect(cache.get('a'), equals([0.1, 0.2]));

      cache.put('c', [0.5, 0.6]);
      expect(cache.containsKey('a'), isTrue);
      expect(cache.containsKey('b'), isFalse);
      expect(cache.containsKey('c'), isTrue);
    });

    test('returns unmodifiable lists and supports remove/clear', () {
      final cache = WaveformCache();
      cache.put('k', [0.2, 0.8]);
      final stored = cache.get('k')!;
      expect(() => stored[0] = 0.9, throwsUnsupportedError);

      cache.remove('k');
      expect(cache.length, 0);
      cache.put('x', [0.1]);
      cache.clear();
      expect(cache.length, 0);
    });
  });
}
