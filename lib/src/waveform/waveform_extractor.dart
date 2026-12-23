import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/wave_audio_source.dart';
import 'deterministic_extractor.dart';
import 'file_bytes_reader.dart';
import 'wav_pcm_parser.dart';
import 'waveform_cache.dart';
import 'web_audio_extractor.dart';

/// Strategy interface for extracting normalized waveform amplitudes (`0.0..1.0`)
/// from a [WaveAudioSource].
///
/// Implement this interface to plug in native decoders (such as `just_waveform`
/// or FFmpeg), backend waveform APIs, or custom caching layers.
abstract interface class WaveformExtractor {
  /// Extracts [targetSamples] normalized amplitude values (`0.0..1.0`) for
  /// [source], or returns `null` if this extractor cannot handle [source].
  Future<List<double>?> extract(
    WaveAudioSource source, {
    int targetSamples = CompositeWaveformExtractor.defaultSampleCount,
  });
}

/// Extracts real PCM amplitudes from WAV sources (URL, Asset, File, or Bytes)
/// using [WavPcmParser] inside a background isolate.
class WavPcmWaveformExtractor implements WaveformExtractor {
  /// Creates a [WavPcmWaveformExtractor].
  ///
  /// - [httpClient]: Optional reusable [http.Client] for downloading WAV URLs.
  /// - [httpTimeout]: Maximum duration to wait for remote WAV downloads.
  /// - [maxDownloadBytes]: Upper bound in bytes to protect memory (default 20 MB).
  WavPcmWaveformExtractor({
    http.Client? httpClient,
    this.httpTimeout = const Duration(seconds: 15),
    this.maxDownloadBytes = 20 * 1024 * 1024,
  }) : _httpClient = httpClient;

  final http.Client? _httpClient;

  /// Timeout applied when fetching remote WAV files over HTTP.
  final Duration httpTimeout;

  /// Maximum allowed file/download size in bytes (prevents OOM on huge files).
  final int maxDownloadBytes;

  @override
  Future<List<double>?> extract(
    WaveAudioSource source, {
    int targetSamples = CompositeWaveformExtractor.defaultSampleCount,
  }) async {
    if (source case FileAudioSource(:final filePath)) {
      if (!_looksLikeWav(filePath)) return null;
      // Read inside the isolate, so the file is never copied between heaps.
      return compute(
        _parseWavFileTask,
        (filePath, maxDownloadBytes, targetSamples),
      );
    }
    final bytes = await _loadCandidateWavBytes(source);
    if (bytes == null || !WavPcmParser.isWavHeader(bytes)) return null;
    return WavPcmParser.parseInIsolate(bytes, targetSamples: targetSamples);
  }

  Future<Uint8List?> _loadCandidateWavBytes(WaveAudioSource source) async {
    switch (source) {
      case BytesAudioSource(:final bytes):
        if (bytes.length > maxDownloadBytes) return null;
        return WavPcmParser.isWavHeader(bytes) ? bytes : null;

      case AssetAudioSource(:final bundleKey):
        if (!_looksLikeWav(bundleKey)) return null;
        try {
          final byteData = await rootBundle.load(bundleKey);
          if (byteData.lengthInBytes > maxDownloadBytes) return null;
          return byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          );
        } catch (_) {
          return null;
        }

      case FileAudioSource():
        return null; // Handled in [extract].

      case UrlAudioSource(:final url, :final headers):
        if (!_looksLikeWav(url)) return null;
        return _downloadBytes(
          url,
          headers: headers,
          client: _httpClient,
          timeout: httpTimeout,
          maxBytes: maxDownloadBytes,
        );
    }
  }

  static bool _looksLikeWav(String pathOrUrl) {
    final clean = pathOrUrl.split('?').first.split('#').first.toLowerCase();
    return clean.endsWith('.wav') || clean.endsWith('.wave');
  }
}

/// Extracts real waveform amplitudes from compressed audio (MP3, M4A, OGG,
/// WAV, etc.) on Flutter Web using the browser's Web Audio API.
///
/// Always returns `null` on non-Web platforms.
class WebAudioWaveformExtractor implements WaveformExtractor {
  /// Creates a [WebAudioWaveformExtractor].
  WebAudioWaveformExtractor({
    http.Client? httpClient,
    this.httpTimeout = const Duration(seconds: 15),
    this.maxDownloadBytes = 20 * 1024 * 1024,
  }) : _httpClient = httpClient;

  final http.Client? _httpClient;

  /// Timeout applied when fetching remote audio on Web.
  final Duration httpTimeout;

  /// Maximum allowed byte size to decode in browser memory.
  final int maxDownloadBytes;

  @override
  Future<List<double>?> extract(
    WaveAudioSource source, {
    int targetSamples = CompositeWaveformExtractor.defaultSampleCount,
  }) async {
    if (!kIsWeb) return null;

    final bytes = await _loadBytes(source);
    if (bytes == null || bytes.isEmpty) return null;
    return decodeWithWebAudio(bytes, targetSamples: targetSamples);
  }

  Future<Uint8List?> _loadBytes(WaveAudioSource source) async {
    switch (source) {
      case BytesAudioSource(:final bytes):
        return bytes.length <= maxDownloadBytes ? bytes : null;
      case AssetAudioSource(:final bundleKey):
        try {
          final data = await rootBundle.load(bundleKey);
          if (data.lengthInBytes > maxDownloadBytes) return null;
          return data.buffer
              .asUint8List(data.offsetInBytes, data.lengthInBytes);
        } catch (_) {
          return null;
        }
      case UrlAudioSource(:final url, :final headers):
        return _downloadBytes(
          url,
          headers: headers,
          client: _httpClient,
          timeout: httpTimeout,
          maxBytes: maxDownloadBytes,
        );
      case FileAudioSource():
        return null;
    }
  }
}

Future<List<double>?> _parseWavFileTask((String, int, int) request) async {
  final (path, maxBytes, targetSamples) = request;
  final bytes = await readLocalFileBytes(path, maxBytes: maxBytes);
  if (bytes == null) return null;
  return WavPcmParser.parse(bytes, targetSamples: targetSamples);
}

/// Downloads [url], giving up as soon as it turns out larger than [maxBytes].
Future<Uint8List?> _downloadBytes(
  String url, {
  required Map<String, String>? headers,
  required http.Client? client,
  required Duration timeout,
  required int maxBytes,
}) async {
  final effectiveClient = client ?? http.Client();
  try {
    final request = http.Request('GET', Uri.parse(url));
    if (headers != null) request.headers.addAll(headers);

    final response = await effectiveClient.send(request).timeout(timeout);
    if (response.statusCode != 200 ||
        (response.contentLength ?? 0) > maxBytes) {
      // Cancel the body so a shared client can release the connection.
      unawaited(response.stream.listen(null).cancel());
      return null;
    }

    final builder = BytesBuilder(copy: false);
    await for (final chunk in response.stream.timeout(timeout)) {
      builder.add(chunk);
      if (builder.length > maxBytes) return null;
    }
    return builder.takeBytes();
  } catch (_) {
    return null;
  } finally {
    if (client == null) effectiveClient.close();
  }
}

/// Default multi-stage waveform extraction pipeline with bounded LRU caching.
///
/// Extraction priority order:
/// 1. Precomputed [WaveAudioSource.waveform] (instant, 0 ms)
/// 2. In-memory [WaveformCache] (resolution-independent LRU hit)
/// 3. Optional user-provided [customExtractor]
/// 4. [WavPcmWaveformExtractor] (real RIFF/WAVE PCM parsing in Isolate)
/// 5. [WebAudioWaveformExtractor] (real MP3/M4A/OGG/WAV decode on Web)
/// 6. [DeterministicWaveformExtractor] (fast deterministic visual fallback)
class CompositeWaveformExtractor implements WaveformExtractor {
  /// Creates a [CompositeWaveformExtractor].
  CompositeWaveformExtractor({
    WaveformCache? cache,
    this.customExtractor,
    WavPcmWaveformExtractor? wavExtractor,
    WebAudioWaveformExtractor? webExtractor,
    this.fallbackExtractor = const DeterministicWaveformExtractor(),
  })  : cache = cache ?? WaveformCache(),
        _wavExtractor = wavExtractor ?? WavPcmWaveformExtractor(),
        _webExtractor = webExtractor ?? WebAudioWaveformExtractor();

  /// Default number of normalized amplitude samples extracted per track.
  static const int defaultSampleCount = 256;

  /// Shared default extractor instance used by `WaveformPlayerController`.
  static final CompositeWaveformExtractor instance =
      CompositeWaveformExtractor();

  /// Resolution-independent LRU cache of normalized amplitudes (`0.0..1.0`).
  final WaveformCache cache;

  /// Optional pluggable extractor invoked before built-in extractors.
  final WaveformExtractor? customExtractor;

  final WavPcmWaveformExtractor _wavExtractor;
  final WebAudioWaveformExtractor _webExtractor;
  final Map<String, Future<List<double>>> _inFlight = {};

  /// Sources no decoder could read, with the time decoding may be retried.
  ///
  /// Fallback shapes are not cached, so a source that failed once (for example
  /// while offline) still gets its real waveform later. The delay keeps lists
  /// from downloading an undecodable file again on every scroll.
  final Map<String, DateTime> _retryAfter = {};
  static const Duration _retryDelay = Duration(minutes: 1);

  /// Fallback extractor invoked if no real decoder produced samples.
  final WaveformExtractor fallbackExtractor;

  @override
  Future<List<double>> extract(
    WaveAudioSource source, {
    int targetSamples = defaultSampleCount,
  }) {
    // 1. Precomputed peaks attached directly to the audio source.
    final precomputed = source.waveform;
    if (precomputed != null && precomputed.isNotEmpty) {
      return Future<List<double>>.value(
        List<double>.unmodifiable(
          precomputed.map((v) => v.isFinite ? v.clamp(0.0, 1.0) : 0.0),
        ),
      );
    }

    final key = source.cacheKey;
    if (source is FileAudioSource && !cache.containsKey(key)) {
      // The same path may hold a new recording by now.
      return localFileStamp(source.filePath).then(
        (stamp) => _extractCached(
          source,
          stamp == null ? key : '$key#$stamp',
          targetSamples,
        ),
      );
    }
    return _extractCached(source, key, targetSamples);
  }

  Future<List<double>> _extractCached(
    WaveAudioSource source,
    String key,
    int targetSamples,
  ) {
    // 2. Resolution-independent LRU cache lookup.
    final cached = cache.get(key);
    if (cached != null) {
      return Future<List<double>>.value(cached);
    }

    // Coalesce concurrent requests for the same source key to avoid duplicate
    // network fetches, file reads, or isolate work.
    // Note: block body returning `void` is critical — an arrow returning
    // `_inFlight.remove(key)` would return the Future itself and deadlock!
    return _inFlight.putIfAbsent(key, () {
      return _runExtractionPipeline(
        source,
        key: key,
        targetSamples: targetSamples,
      ).whenComplete(() {
        _inFlight.remove(key);
      });
    });
  }

  Future<List<double>> _runExtractionPipeline(
    WaveAudioSource source, {
    required String key,
    required int targetSamples,
  }) async {
    // New headers (such as a refreshed token) deserve a new attempt at once.
    final attempt = source is UrlAudioSource ? '$key#${source.hashCode}' : key;
    final retryAt = _retryAfter[attempt];
    final skipDecoders = retryAt != null && DateTime.now().isBefore(retryAt);

    // 3. Optional user-supplied custom extractor.
    List<double>? extracted;
    if (customExtractor != null && !skipDecoders) {
      try {
        extracted = await customExtractor!.extract(
          source,
          targetSamples: targetSamples,
        );
      } catch (_) {
        extracted = null;
      }
    }

    // 4. Built-in real WAV PCM parser (Isolate-backed).
    if ((extracted == null || extracted.isEmpty) && !skipDecoders) {
      extracted = await _wavExtractor.extract(
        source,
        targetSamples: targetSamples,
      );
    }

    // 5. Built-in Web Audio API decoder (Web only).
    if ((extracted == null || extracted.isEmpty) && kIsWeb && !skipDecoders) {
      extracted = await _webExtractor.extract(
        source,
        targetSamples: targetSamples,
      );
    }

    // 6. Deterministic fallback extractor.
    final isFallback = extracted == null || extracted.isEmpty;
    if (isFallback) {
      extracted = await fallbackExtractor.extract(
        source,
        targetSamples: targetSamples,
      );
    }

    final safeResult = (extracted != null && extracted.isNotEmpty)
        ? List<double>.unmodifiable(
            extracted.map((v) => v.isFinite ? v.clamp(0.0, 1.0) : 0.0),
          )
        : DeterministicWaveformExtractor.generate(
            source.cacheKey,
            targetSamples: targetSamples,
          );

    if (!isFallback) {
      _retryAfter.remove(attempt);
      cache.put(key, safeResult);
    } else if (!skipDecoders) {
      if (_retryAfter.length >= cache.maxEntries) _retryAfter.clear();
      _retryAfter[attempt] = DateTime.now().add(_retryDelay);
    }
    return safeResult;
  }
}
