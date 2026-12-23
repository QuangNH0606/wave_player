import 'package:flutter/foundation.dart';

/// Represents an audio source supported by `wave_player`.
///
/// Use one of the named factory constructors to create a source:
/// - [WaveAudioSource.url] for remote HTTP/HTTPS audio streams.
/// - [WaveAudioSource.asset] for bundled Flutter assets.
/// - [WaveAudioSource.file] for local filesystem paths.
/// - [WaveAudioSource.bytes] for in-memory audio byte buffers.
///
/// You may optionally attach precomputed normalized [waveform] peaks (values in
/// the `0.0` to `1.0` range) to render the waveform instantaneously without
/// downloading or decoding audio data.
@immutable
sealed class WaveAudioSource {
  const WaveAudioSource({this.waveform});

  /// Creates an audio source backed by a remote HTTP or HTTPS [url].
  ///
  /// Optional HTTP [headers] (for example, authorization tokens) are forwarded
  /// to both the audio engine and the WAV waveform extractor.
  const factory WaveAudioSource.url(
    String url, {
    Map<String, String>? headers,
    List<double>? waveform,
  }) = UrlAudioSource;

  /// Creates an audio source backed by a Flutter asset at [assetPath].
  ///
  /// Specify [package] if the asset lives inside a separate Flutter package.
  const factory WaveAudioSource.asset(
    String assetPath, {
    String? package,
    List<double>? waveform,
  }) = AssetAudioSource;

  /// Creates an audio source backed by a local file at [filePath].
  const factory WaveAudioSource.file(
    String filePath, {
    List<double>? waveform,
  }) = FileAudioSource;

  /// Creates an audio source backed by raw in-memory [bytes].
  ///
  /// Provide [mimeType] (defaults to `'audio/mpeg'`) to help the underlying
  /// player identify the container format. Provide [cacheKey] to avoid hashing
  /// the byte buffer when caching waveforms.
  const factory WaveAudioSource.bytes(
    Uint8List bytes, {
    String? mimeType,
    String? cacheKey,
    List<double>? waveform,
  }) = BytesAudioSource;

  /// Optional precomputed waveform amplitudes normalized to `0.0..1.0`.
  ///
  /// When provided and non-empty, waveform extraction is skipped completely.
  final List<double>? waveform;

  /// Stable key identifying this audio source for caching and deterministic
  /// fallback waveform generation.
  String get cacheKey;
}

/// An audio source loaded from a remote HTTP/HTTPS URL.
@immutable
final class UrlAudioSource extends WaveAudioSource {
  /// Creates a [UrlAudioSource].
  const UrlAudioSource(
    this.url, {
    this.headers,
    super.waveform,
  });

  /// Remote URL of the audio resource.
  final String url;

  /// Optional HTTP headers sent when fetching or streaming [url].
  final Map<String, String>? headers;

  @override
  String get cacheKey => 'url:$url';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UrlAudioSource &&
        other.url == url &&
        mapEquals(other.headers, headers) &&
        listEquals(other.waveform, waveform);
  }

  @override
  int get hashCode => Object.hash(
        url,
        // `MapEntry` has no value equality, so hash keys and values directly.
        headers == null
            ? null
            : Object.hashAllUnordered(
                headers!.entries.map((e) => Object.hash(e.key, e.value)),
              ),
        waveform == null ? null : Object.hashAll(waveform!),
      );

  @override
  String toString() => 'WaveAudioSource.url($url)';
}

/// An audio source loaded from a Flutter asset bundle.
@immutable
final class AssetAudioSource extends WaveAudioSource {
  /// Creates an [AssetAudioSource].
  const AssetAudioSource(
    this.assetPath, {
    this.package,
    super.waveform,
  });

  /// Path to the asset declared in `pubspec.yaml`.
  final String assetPath;

  /// Optional package name if the asset is located in a dependency package.
  final String? package;

  /// Resolved asset key suitable for `rootBundle.load`.
  String get bundleKey =>
      package == null ? assetPath : 'packages/$package/$assetPath';

  @override
  String get cacheKey => 'asset:$bundleKey';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AssetAudioSource &&
        other.assetPath == assetPath &&
        other.package == package &&
        listEquals(other.waveform, waveform);
  }

  @override
  int get hashCode => Object.hash(
        assetPath,
        package,
        waveform == null ? null : Object.hashAll(waveform!),
      );

  @override
  String toString() => 'WaveAudioSource.asset($bundleKey)';
}

/// An audio source loaded from a local file path.
@immutable
final class FileAudioSource extends WaveAudioSource {
  /// Creates a [FileAudioSource].
  const FileAudioSource(
    this.filePath, {
    super.waveform,
  });

  /// Path to the audio file on the local filesystem.
  final String filePath;

  @override
  String get cacheKey => 'file:$filePath';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FileAudioSource &&
        other.filePath == filePath &&
        listEquals(other.waveform, waveform);
  }

  @override
  int get hashCode => Object.hash(
        filePath,
        waveform == null ? null : Object.hashAll(waveform!),
      );

  @override
  String toString() => 'WaveAudioSource.file($filePath)';
}

/// An audio source loaded from in-memory raw audio bytes.
@immutable
final class BytesAudioSource extends WaveAudioSource {
  /// Creates a [BytesAudioSource].
  const BytesAudioSource(
    this.bytes, {
    this.mimeType,
    String? cacheKey,
    super.waveform,
  }) : _customCacheKey = cacheKey;

  /// Encoded audio bytes.
  final Uint8List bytes;

  /// Optional MIME type (e.g. `'audio/mpeg'`, `'audio/wav'`).
  final String? mimeType;

  final String? _customCacheKey;

  @override
  String get cacheKey => _customCacheKey ?? 'bytes:${_fingerprint(bytes)}';

  static String _fingerprint(Uint8List data) {
    // Fast FNV-1a 32-bit hash sampling up to 256 positions plus total length.
    var hash = 0x811C9DC5 ^ data.length;
    final len = data.length;
    if (len > 0) {
      final step = len <= 256 ? 1 : len ~/ 256;
      for (var i = 0; i < len; i += step) {
        hash ^= data[i];
        hash = (hash * 0x01000193) & 0xFFFFFFFF;
      }
      hash ^= data[len - 1];
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return '${len}_${hash.toRadixString(16)}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BytesAudioSource &&
        other.cacheKey == cacheKey &&
        other.mimeType == mimeType &&
        other.bytes.length == bytes.length &&
        listEquals(other.waveform, waveform);
  }

  @override
  int get hashCode => Object.hash(
        cacheKey,
        mimeType,
        bytes.length,
        waveform == null ? null : Object.hashAll(waveform!),
      );

  @override
  String toString() =>
      'WaveAudioSource.bytes(${bytes.length} bytes, mimeType: $mimeType)';
}
