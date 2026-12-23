import 'dart:async';

import 'package:wave_player/wave_player.dart';

/// Deterministic in-memory [WaveAudioEngine] for unit and widget testing.
class FakeAudioEngine implements WaveAudioEngine {
  FakeAudioEngine({
    this.loadDuration = const Duration(seconds: 60),
    this.loadDelay = Duration.zero,
    this.failNextLoad = false,
    this.loadErrorMessage = 'Simulated load failure',
    this.failPlay = false,
    this.playCompletesOnStop = false,
  });

  Duration loadDuration;
  Duration loadDelay;
  bool failNextLoad;
  String loadErrorMessage;
  bool failPlay;

  /// Mirrors just_audio, whose `play()` completes only once playback stops.
  bool playCompletesOnStop;
  Completer<void>? _playing;

  final List<WaveAudioSource> loadedSources = [];
  final List<Duration> seekCalls = [];
  int playCallCount = 0;
  int pauseCallCount = 0;
  int stopCallCount = 0;
  bool disposed = false;

  final _positionController = StreamController<Duration>.broadcast();
  final _bufferedController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration?>.broadcast();
  final _statusController = StreamController<WavePlaybackStatus>.broadcast();

  Duration _position = Duration.zero;
  Duration _bufferedPosition = Duration.zero;
  Duration? _duration;
  double _speed = 1.0;
  double _volume = 1.0;
  WaveLoopMode _loopMode = WaveLoopMode.off;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<Duration> get bufferedPositionStream => _bufferedController.stream;

  @override
  Stream<Duration?> get durationStream => _durationController.stream;

  @override
  Stream<WavePlaybackStatus> get statusStream => _statusController.stream;

  @override
  Duration get position => _position;

  @override
  Duration get bufferedPosition => _bufferedPosition;

  @override
  Duration? get duration => _duration;

  @override
  double get speed => _speed;

  @override
  double get volume => _volume;

  @override
  WaveLoopMode get loopMode => _loopMode;

  void emitPosition(Duration pos) {
    _position = pos;
    if (!_positionController.isClosed) _positionController.add(pos);
  }

  void emitBuffered(Duration buffered) {
    _bufferedPosition = buffered;
    if (!_bufferedController.isClosed) _bufferedController.add(buffered);
  }

  void emitDuration(Duration? dur) {
    _duration = dur;
    if (!_durationController.isClosed) _durationController.add(dur);
  }

  void emitStatus(WavePlaybackStatus status) {
    if (!_statusController.isClosed) _statusController.add(status);
  }

  void emitCompleted() {
    emitStatus(WavePlaybackStatus.completed);
  }

  @override
  Future<Duration?> load(WaveAudioSource source) async {
    loadedSources.add(source);
    if (loadDelay > Duration.zero) {
      await Future<void>.delayed(loadDelay);
    }
    if (failNextLoad) {
      failNextLoad = false;
      throw Exception(loadErrorMessage);
    }
    _position = Duration.zero;
    _duration = loadDuration;
    emitDuration(loadDuration);
    return loadDuration;
  }

  @override
  Future<void> play() async {
    playCallCount++;
    if (failPlay) {
      throw Exception('Simulated play failure');
    }
    emitStatus(WavePlaybackStatus.playing);
    if (playCompletesOnStop) {
      await (_playing ??= Completer<void>()).future;
    }
  }

  void _finishPlay() {
    _playing?.complete();
    _playing = null;
  }

  @override
  Future<void> pause() async {
    pauseCallCount++;
    _finishPlay();
    emitStatus(WavePlaybackStatus.paused);
  }

  @override
  Future<void> stop() async {
    stopCallCount++;
    _finishPlay();
    _position = Duration.zero;
    emitStatus(WavePlaybackStatus.ready);
  }

  @override
  Future<void> seek(Duration position) async {
    seekCalls.add(position);
    emitPosition(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
  }

  @override
  Future<void> setLoopMode(WaveLoopMode mode) async {
    _loopMode = mode;
  }

  @override
  Future<void> dispose() async {
    if (disposed) return;
    disposed = true;
    await _positionController.close();
    await _bufferedController.close();
    await _durationController.close();
    await _statusController.close();
  }
}
