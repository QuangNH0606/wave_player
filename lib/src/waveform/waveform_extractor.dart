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

      case FileAudioSource(:final filePath):
        if (!_looksLikeWav(filePath)) return null;
        return readLocalFileBytes(filePath, maxBytes: maxDownloadBytes);

      case UrlAudioSource(:final url, :final headers):
        if (!_looksLikeWav(url)) return null;
        return _downloadBytes(url, headers: headers);
    }
  }

  Future<Uint8List?> _downloadBytes(
    String url, {
    Map<String, String>? headers,
  }) async {
    final client = _httpClient ?? http.Client();
    final ownsClient = _httpClient == null;
    try {
      final request = http.Request('GET', Uri.parse(url));
      if (headers != null) {
        request.headers.addAll(headers);
      }

      final streamed = await client.send(request).timeout(httpTimeout);
      if (streamed.statusCode != 200) return null;

      final contentLength = streamed.contentLength;
      if (contentLength != null && contentLength > maxDownloadBytes) {
        return null;
      }

      final builder = BytesBuilder(copy: false);
      await for (final chunk in streamed.stream.timeout(httpTimeout)) {
        builder.add(chunk);
        if (builder.length > maxDownloadBytes) {
          return null;
        }
      }
      return builder.takeBytes();
    } catch (_) {
      return null;
    } finally {
      if (ownsClient) {
        client.close();
      }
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
        final client = _httpClient ?? http.Client();
        final ownsClient = _httpClient == null;
        try {
          final response = await client
              .get(Uri.parse(url), headers: headers)
              .timeout(httpTimeout);
          if (response.statusCode != 200) return null;
          if (response.bodyBytes.length > maxDownloadBytes) return null;
          return response.bodyBytes;
        } catch (_) {
          return null;
        } finally {
          if (ownsClient) {
            client.close();
          }
        }
      case FileAudioSource():
        return null;
    }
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

    // 2. Resolution-independent LRU cache lookup.
    final key = source.cacheKey;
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
        targetSamples: targetSamples,
      ).whenComplete(() {
        _inFlight.remove(key);
      });
    });
  }

  Future<List<double>> _runExtractionPipeline(
    WaveAudioSource source, {
    required int targetSamples,
  }) async {
    // 3. Optional user-supplied custom extractor.
    List<double>? extracted;
    if (customExtractor != null) {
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
    if (extracted == null || extracted.isEmpty) {
      extracted = await _wavExtractor.extract(
        source,
        targetSamples: targetSamples,
      );
    }

    // 5. Built-in Web Audio API decoder (Web only).
    if ((extracted == null || extracted.isEmpty) && kIsWeb) {
      extracted = await _webExtractor.extract(
        source,
        targetSamples: targetSamples,
      );
    }

    // 6. Deterministic fallback extractor.
    if (extracted == null || extracted.isEmpty) {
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

    cache.put(source.cacheKey, safeResult);
    return safeResult;
  }
}
