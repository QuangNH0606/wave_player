import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as ja;

import '../waveform/wav_pcm_parser.dart';
import 'temp_audio_file.dart';
import 'wave_audio_engine.dart';
import 'wave_audio_source.dart';

/// Default [WaveAudioEngine] implementation powered by `just_audio`.
///
/// Works out of the box on Android, iOS, Web, and macOS. On Windows and Linux,
/// pair with `just_audio_media_kit` or provide a custom [WaveAudioEngine].
class JustAudioEngine implements WaveAudioEngine {
  /// Creates a [JustAudioEngine], optionally wrapping an existing
  /// [ja.AudioPlayer].
  JustAudioEngine({ja.AudioPlayer? player})
      : _player = player ??
            ja.AudioPlayer(useProxyForRequestHeaders: !_avoidLocalProxy),
        _ownsPlayer = player == null {
    _stateSubscription = _player.playerStateStream.listen(_handlePlayerState);
    _errorSubscription = _player.errorStream.listen((error) {
      if (!_statusController.isClosed) _statusController.addError(error);
    });
  }

  /// just_audio serves in-memory audio and custom headers through a plain HTTP
  /// proxy on 127.0.0.1, which Android blocks unless the app opts in to
  /// cleartext traffic. ExoPlayer can send headers and read files by itself.
  static bool get _avoidLocalProxy =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  final ja.AudioPlayer _player;
  final bool _ownsPlayer;
  final StreamController<WavePlaybackStatus> _statusController =
      StreamController<WavePlaybackStatus>.broadcast();
  StreamSubscription<ja.PlayerState>? _stateSubscription;
  StreamSubscription<ja.PlayerException>? _errorSubscription;

  bool _hasStartedPlayback = false;
  bool _isDisposed = false;
  int _loadCount = 0;
  String? _tempFilePath;

  void _handlePlayerState(ja.PlayerState state) {
    if (_isDisposed) return;

    final WavePlaybackStatus mapped;
    switch (state.processingState) {
      case ja.ProcessingState.idle:
        mapped = WavePlaybackStatus.idle;
      case ja.ProcessingState.loading:
        mapped = WavePlaybackStatus.loading;
      case ja.ProcessingState.buffering:
        mapped = WavePlaybackStatus.buffering;
      case ja.ProcessingState.completed:
        mapped = WavePlaybackStatus.completed;
      case ja.ProcessingState.ready:
        if (state.playing) {
          _hasStartedPlayback = true;
          mapped = WavePlaybackStatus.playing;
        } else {
          mapped = _hasStartedPlayback
              ? WavePlaybackStatus.paused
              : WavePlaybackStatus.ready;
        }
    }

    if (!_statusController.isClosed) {
      _statusController.add(mapped);
    }
  }

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Duration> get bufferedPositionStream => _player.bufferedPositionStream;

  @override
  Stream<Duration?> get durationStream => _player.durationStream;

  @override
  Stream<WavePlaybackStatus> get statusStream => _statusController.stream;

  @override
  Duration get position => _player.position;

  @override
  Duration get bufferedPosition => _player.bufferedPosition;

  @override
  Duration? get duration => _player.duration;

  @override
  double get speed => _player.speed;

  @override
  double get volume => _player.volume;

  @override
  WaveLoopMode get loopMode =>
      _player.loopMode == ja.LoopMode.one ? WaveLoopMode.one : WaveLoopMode.off;

  @override
  Future<Duration?> load(WaveAudioSource source) async {
    _hasStartedPlayback = false;
    final loadId = ++_loadCount;

    String? tempFilePath;
    if (source case BytesAudioSource(:final bytes) when _avoidLocalProxy) {
      tempFilePath = await writeTempAudioFile(bytes);
      if (_isDisposed || loadId != _loadCount) {
        // A newer load took over while the file was being written.
        if (tempFilePath != null) await deleteTempAudioFile(tempFilePath);
        return null;
      }
    }

    final previousTempFile = _tempFilePath;
    _tempFilePath = tempFilePath;
    try {
      return await (tempFilePath != null
          ? _player.setFilePath(tempFilePath)
          : _setSource(source));
    } finally {
      if (previousTempFile != null) await deleteTempAudioFile(previousTempFile);
    }
  }

  Future<Duration?> _setSource(WaveAudioSource source) {
    switch (source) {
      case UrlAudioSource(:final url, :final headers):
        return _player.setUrl(url, headers: headers);
      case AssetAudioSource(:final assetPath, :final package):
        return _player.setAsset(assetPath, package: package);
      case FileAudioSource(:final filePath):
        return _player.setFilePath(filePath);
      case BytesAudioSource(:final bytes, :final mimeType):
        return _player.setAudioSource(
          _BytesAudioSource(
            bytes,
            contentType: mimeType ??
                (WavPcmParser.isWavHeader(bytes) ? 'audio/wav' : 'audio/mpeg'),
          ),
        );
    }
  }

  @override
  Future<void> play() async {
    _hasStartedPlayback = true;
    await _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    _hasStartedPlayback = false;
    // just_audio remembers its position across `stop()`.
    await _player.pause();
    try {
      await _player.seek(Duration.zero);
    } finally {
      await _player.stop();
    }
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> setLoopMode(WaveLoopMode mode) => _player.setLoopMode(
        mode == WaveLoopMode.one ? ja.LoopMode.one : ja.LoopMode.off,
      );

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await _stateSubscription?.cancel();
    _stateSubscription = null;
    await _errorSubscription?.cancel();
    _errorSubscription = null;
    await _statusController.close();
    if (_ownsPlayer) {
      await _player.dispose();
    }
    final tempFile = _tempFilePath;
    _tempFilePath = null;
    if (tempFile != null) await deleteTempAudioFile(tempFile);
  }
}

/// Internal `just_audio` source serving an in-memory [Uint8List] with range
/// request support on native platforms and data URI fallback on Web.
// ignore: experimental_member_use
class _BytesAudioSource extends ja.StreamAudioSource {
  _BytesAudioSource(this._bytes, {required this.contentType});

  final Uint8List _bytes;
  final String contentType;

  @override
  // ignore: experimental_member_use
  Future<ja.StreamAudioResponse> request([int? start, int? end]) async {
    final safeStart = (start ?? 0).clamp(0, _bytes.length);
    final safeEnd = (end ?? _bytes.length).clamp(safeStart, _bytes.length);
    // ignore: experimental_member_use
    // Zero-copy view slice prevents multi-MB allocations on seek/range reads.
    // ignore: experimental_member_use
    return ja.StreamAudioResponse(
      sourceLength: _bytes.length,
      contentLength: safeEnd - safeStart,
      offset: safeStart,
      stream: Stream<List<int>>.value(
        Uint8List.sublistView(_bytes, safeStart, safeEnd),
      ),
      contentType: contentType,
    );
  }
}
