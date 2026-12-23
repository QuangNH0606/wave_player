import 'dart:collection';
import 'dart:typed_data';

/// Bounded Least-Recently-Used (LRU) cache for normalized waveform amplitude
/// arrays (`0.0..1.0`).
///
/// Because cached waveforms are resolution-independent, a single entry serves
/// any widget width or height via `WaveformResampler`.
class WaveformCache {
  /// Creates a [WaveformCache] retaining at most [maxEntries] items.
  WaveformCache({this.maxEntries = 100})
      : assert(maxEntries > 0, 'maxEntries must be positive');

  /// Maximum number of waveform entries stored in memory.
  final int maxEntries;

  final LinkedHashMap<String, List<double>> _entries = LinkedHashMap();

  /// Number of entries currently stored in the cache.
  int get length => _entries.length;

  /// Whether [key] is present in the cache without altering LRU order.
  bool containsKey(String key) => _entries.containsKey(key);

  /// Retrieves cached waveform samples for [key] and marks the entry as most
  /// recently used, or returns `null` on a cache miss.
  List<double>? get(String key) {
    final existing = _entries.remove(key);
    if (existing == null) return null;
    _entries[key] = existing;
    return existing;
  }

  /// Stores an unmodifiable copy of [samples] under [key], evicting the least
  /// recently used entry when capacity is reached.
  void put(String key, List<double> samples) {
    _entries.remove(key);
    while (_entries.length >= maxEntries) {
      _entries.remove(_entries.keys.first);
    }
    // Typed data stores raw doubles instead of one heap object per sample.
    _entries[key] = Float64List.fromList(samples).asUnmodifiableView();
  }

  /// Removes a single entry identified by [key].
  void remove(String key) {
    _entries.remove(key);
  }

  /// Removes all cached waveform entries to free memory.
  void clear() {
    _entries.clear();
  }
}
