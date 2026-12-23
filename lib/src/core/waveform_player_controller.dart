import 'dart:async';

import 'package:flutter/foundation.dart';

import '../waveform/deterministic_extractor.dart';
import '../waveform/waveform_extractor.dart';
import 'just_audio_engine.dart';
import 'wave_audio_coordinator.dart';
import 'wave_audio_engine.dart';
import 'wave_audio_source.dart';
import 'wave_player_state.dart';

/// Reactive controller managing audio playback, waveform extraction, and
/// lifecycle state for `WaveformPlayer` and composable wave widgets.
///
/// Implements [ChangeNotifier] and [ValueListenable<WavePlayerState>], so UI
/// widgets can listen directly with [ListenableBuilder] or
/// [ValueListenableBuilder] without timers or polling.
///
/// ```dart
/// final controller = WaveformPlayerController(
///   initialSource: const WaveAudioSource.url('https://example.com/song.mp3'),
/// );
///
/// // Later (completes once playback is requested, not when the track ends):
/// await controller.play();
/// await controller.setSpeed(1.5);
/// await controller.seekBy(const Duration(seconds: 10));
/// controller.dispose();
/// ```
class WaveformPlayerController extends ChangeNotifier
    implements ValueListenable<WavePlayerState>, CoordinatedPlayback {
  /// Creates a [WaveformPlayerController].
  ///
  /// When [initialSource] is provided, loading begins immediately.
  /// Provide a custom [engine] (for example on Windows/Linux or in tests),
  /// custom [extractor], or scoped [coordinator] as needed.
  ///
  /// Playback that receives no audio for [stallTimeout] is reported as an
  /// error, so the user can retry. Pass `null` to keep waiting.
  WaveformPlayerController({
    WaveAudioSource? initialSource,
    bool autoPlay = false,
    this.exclusivePlayback = true,
    this.playbackGroup = WaveAudioCoordinator.defaultGroup,
    WaveAudioEngine? engine,
    WaveformExtractor? extractor,
    WaveAudioCoordinator? coordinator,
    double initialSpeed = 1.0,
    double initialVolume = 1.0,
    WaveLoopMode initialLoopMode = WaveLoopMode.off,
    int waveformSampleCount = CompositeWaveformExtractor.defaultSampleCount,
    this.stallTimeout = const Duration(seconds: 20),
    this.onPlayingChanged,
    this.onPositionChanged,
    this.onCompleted,
    this.onError,
  })  : _engine = engine ?? JustAudioEngine(),
        _ownsEngine = engine == null,
        _extractor = extractor ?? CompositeWaveformExtractor.instance,
        _coordinator = coordinator ?? WaveAudioCoordinator.instance,
        _waveformSampleCount = waveformSampleCount,
        _state = WavePlayerState(
          speed: initialSpeed.clamp(0.25, 4.0),
          volume: initialVolume.clamp(0.0, 1.0),
          loopMode: initialLoopMode,
        ) {
    _coordinator.register(this);
    _subscribeToEngine();

    if (initialSource != null) {
      unawaited(load(initialSource, autoPlay: autoPlay));
    }
  }

  /// Whether starting playback pauses other players in [playbackGroup].
  final bool exclusivePlayback;

  /// Coordination group used by [WaveAudioCoordinator].
  final String playbackGroup;

  /// How long playback may buffer without receiving any audio before it counts
  /// as failed, or `null` to wait forever.
  ///
  /// Some platforms, such as iOS, never report a connection lost mid-track.
  final Duration? stallTimeout;

  /// Optional callback fired whenever [isPlaying] changes.
  final ValueChanged<bool>? onPlayingChanged;

  /// Optional callback fired whenever the playback position changes.
  final ValueChanged<Duration>? onPositionChanged;

  /// Optional callback fired when audio playback reaches the end of the track.
  final VoidCallback? onCompleted;

  /// Optional callback fired when loading or playback encounters an error.
  final ValueChanged<String>? onError;

  final WaveAudioEngine _engine;
  final bool _ownsEngine;
  final WaveformExtractor _extractor;
  final WaveAudioCoordinator _coordinator;
  final int _waveformSampleCount;

  WavePlayerState _state;
  int _loadGeneration = 0;
  bool _isScrubbing = false;
  int _activeSeekCount = 0;
  bool _handlingCompletion = false;
  bool _isLoadingSource = false;

  // Commands received while a source is loading, applied once it is ready.
  bool _playAfterLoad = false;
  Duration? _seekAfterLoad;

  // Set when a new source replaces the one being scrubbed: the rest of that
  // gesture refers to the old timeline.
  bool _ignoreScrub = false;

  // Whether `retry()` should resume playback that broke halfway through.
  bool _failedWhilePlaying = false;

  bool _isDisposed = false;

  // Whether the user currently wants audio to play. Kept apart from the status
  // because `buffering` alone does not say if playback was requested.
  bool _playRequested = false;

  // Bumped by every play/pause/stop/load so a pending `play()` can tell that a
  // newer command replaced it while it was waiting.
  int _playbackCommand = 0;

  // Pause/stop calls the engine has not finished yet. `playing` events that
  // were queued before them are stale and must not flip the status back.
  int _pendingHalts = 0;

  // Whether the engine may still consider itself playing. just_audio keeps its
  // "playing" flag after a track completes or fails, and would start the next
  // source by itself.
  bool _engineActive = false;

  bool _lastAutoPlay = false;

  Timer? _stallTimer;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _bufferedSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<WavePlaybackStatus>? _statusSub;

  /// Current immutable [WavePlayerState].
  WavePlayerState get state => _state;

  @override
  WavePlayerState get value => _state;

  /// Whether this controller has been disposed.
  bool get isDisposed => _isDisposed;

  /// Whether audio is currently playing.
  @override
  bool get isPlaying => _state.isPlaying;

  /// Whether the audio source is currently loading.
  bool get isLoading => _state.isLoading;

  /// Whether audio playback is currently buffering.
  bool get isBuffering => _state.isBuffering;

  /// Whether the player is in an error state.
  bool get hasError => _state.hasError;

  /// Current error message, if any.
  String? get errorMessage => _state.errorMessage;

  /// Current playback position.
  Duration get position => _state.position;

  /// Furthest buffered position.
  Duration get bufferedPosition => _state.bufferedPosition;

  /// Total duration of the current track.
  Duration get duration => _state.duration;

  /// Current playback progress (`0.0` to `1.0`).
  double get progress => _state.progress;

  /// Current buffered progress (`0.0` to `1.0`).
  double get bufferedProgress => _state.bufferedProgress;

  /// Current playback speed multiplier.
  double get speed => _state.speed;

  /// Current output volume (`0.0` to `1.0`).
  double get volume => _state.volume;

  /// Current loop mode.
  WaveLoopMode get loopMode => _state.loopMode;

  /// Normalized waveform amplitudes (`0.0..1.0`).
  List<double> get waveform => _state.waveform;

  /// Whether the user is currently scrubbing the slider.
  bool get isScrubbing => _isScrubbing;

  void _subscribeToEngine() {
    _positionSub = _engine.positionStream.listen(_onEnginePosition);
    _bufferedSub = _engine.bufferedPositionStream.listen(_onEngineBuffered);
    _durationSub = _engine.durationStream.listen(_onEngineDuration);
    _statusSub = _engine.statusStream.listen(
      _onEngineStatus,
      onError: _onEngineError,
    );
  }

  void _emit(WavePlayerState next) {
    if (_isDisposed || next == _state) return;
    final wasPlaying = _state.isPlaying;
    final previousPos = _state.position;
    final madeProgress = previousPos != next.position ||
        _state.bufferedPosition != next.bufferedPosition;
    _state = next;
    _watchForStall(restart: madeProgress);
    notifyListeners();

    if (wasPlaying != next.isPlaying) {
      onPlayingChanged?.call(next.isPlaying);
    }
    if (previousPos != next.position) {
      onPositionChanged?.call(next.position);
    }
  }

  void _watchForStall({required bool restart}) {
    final timeout = stallTimeout;
    if (timeout == null || !_state.isBuffering || !_playRequested) {
      _stallTimer?.cancel();
      _stallTimer = null;
      return;
    }
    if (_stallTimer != null && !restart) return;
    _stallTimer?.cancel();
    _stallTimer = Timer(timeout, () {
      _stallTimer = null;
      if (!_state.isBuffering || !_playRequested) return;
      _onEngineError(
        'Playback stalled: no audio received for ${timeout.inSeconds} seconds',
      );
    });
  }

  void _onEnginePosition(Duration position) {
    if (_isDisposed ||
        _isLoadingSource ||
        _isScrubbing ||
        _activeSeekCount > 0 ||
        _handlingCompletion ||
        // A failing engine may jump to zero; keep the place for `retry()`.
        _state.hasError) {
      return;
    }
    final clamped = _clampPosition(position);
    _emit(_state.copyWith(position: clamped));
  }

  void _onEngineBuffered(Duration buffered) {
    if (_isDisposed) return;
    _emit(_state.copyWith(bufferedPosition: buffered));
  }

  void _onEngineDuration(Duration? duration) {
    if (_isDisposed || duration == null) return;
    _emit(_state.copyWith(duration: duration));
  }

  Future<void> _halt(Future<void> Function() command) async {
    _pendingHalts++;
    _engineActive = false;
    try {
      await command();
    } catch (_) {
      // Uninitialized or idle engines may reject pause/stop.
    } finally {
      _pendingHalts--;
    }
  }

  void _cancelPlayRequest() {
    _playRequested = false;
    _playbackCommand++;
  }

  /// Playback broke after loading, for example because the network dropped.
  void _onEngineError(Object error) {
    // Errors while loading are reported by `load()` itself.
    if (_isDisposed ||
        _isLoadingSource ||
        _state.hasError ||
        _state.source == null) {
      return;
    }
    _fail(error);
    unawaited(_halt(_engine.pause));
  }

  void _fail(Object error) {
    _failedWhilePlaying = _playRequested;
    _cancelPlayRequest();
    _cancelScrub();
    _coordinator.releaseFocus(this, group: playbackGroup);
    final message = error.toString();
    _emit(
      _state.copyWith(
        status: WavePlaybackStatus.error,
        errorMessage: message,
        isExtractingWaveform: false,
      ),
    );
    onError?.call(message);
  }

  void _cancelScrub() {
    if (!_isScrubbing) return;
    _isScrubbing = false;
    _ignoreScrub = true;
  }

  void _onEngineStatus(WavePlaybackStatus engineStatus) {
    // While a source is loading, `load()` alone drives the status. Events still
    // queued from the previous track must not leak into the new one.
    if (_isDisposed || _isLoadingSource) return;

    if (engineStatus == WavePlaybackStatus.completed) {
      unawaited(_handlePlaybackCompleted());
      return;
    }

    if (_handlingCompletion) return;
    // The newest command wins over events that belong to an earlier one.
    if (_pendingHalts > 0) {
      final isStale = _playRequested
          ? engineStatus == WavePlaybackStatus.paused
          : engineStatus == WavePlaybackStatus.playing ||
              engineStatus == WavePlaybackStatus.buffering;
      if (isStale) return;
    }

    // Engines usually fall back to idle/ready after a failure. Keep the error
    // visible until the user retries or playback really resumes.
    if (_state.hasError &&
        (engineStatus == WavePlaybackStatus.idle ||
            engineStatus == WavePlaybackStatus.ready ||
            engineStatus == WavePlaybackStatus.paused)) {
      return;
    }

    // An idle engine with a known source is simply stopped and can play again.
    final status =
        engineStatus == WavePlaybackStatus.idle && _state.source != null
            ? WavePlaybackStatus.ready
            : engineStatus;

    if (status == WavePlaybackStatus.playing) {
      if (!_playRequested && exclusivePlayback) {
        // Resumed by the system, for example after a phone call.
        unawaited(_coordinator.requestFocus(this, group: playbackGroup));
      }
      _playRequested = true;
      _engineActive = true;
    } else if (status == WavePlaybackStatus.paused) {
      _playRequested = false;
    }

    if (status != WavePlaybackStatus.playing &&
        status != WavePlaybackStatus.buffering) {
      _coordinator.releaseFocus(this, group: playbackGroup);
    }

    _emit(_state.copyWith(status: status));
  }

  Future<void> _handlePlaybackCompleted() async {
    if (_isDisposed || _handlingCompletion) return;
    if (_state.loopMode == WaveLoopMode.one) return;
    // Engines may report completion again after the post-completion pause.
    if (_state.isCompleted && !_playRequested) return;

    _handlingCompletion = true;
    _cancelPlayRequest();
    final command = _playbackCommand;
    try {
      _coordinator.releaseFocus(this, group: playbackGroup);
      _emit(
        _state.copyWith(
          status: WavePlaybackStatus.completed,
          position: Duration.zero,
        ),
      );
      onCompleted?.call();
      // A completion callback may already have started a replay or loaded the
      // next track; resetting the engine now would interrupt it.
      if (_isDisposed || command != _playbackCommand) return;
      await _halt(_engine.pause);
      if (_isDisposed || command != _playbackCommand) return;
      await _engine.seek(Duration.zero);
    } catch (_) {
      // Ignore secondary errors during post-completion reset.
    } finally {
      _handlingCompletion = false;
    }
  }

  /// Loads a new audio [source].
  ///
  /// Cancels any previous in-flight load via generation guarding so rapid
  /// source switches never cause stale state overwrites.
  Future<void> load(
    WaveAudioSource source, {
    bool autoPlay = false,
  }) async {
    if (_isDisposed) return;

    final generation = ++_loadGeneration;
    _cancelPlayRequest();
    _isLoadingSource = true;
    _lastAutoPlay = autoPlay;
    _playAfterLoad = autoPlay;
    _seekAfterLoad = null;
    _failedWhilePlaying = false;
    _cancelScrub();
    _handlingCompletion = false;
    _coordinator.releaseFocus(this, group: playbackGroup);

    final precomputed = _sanitizePrecomputed(source.waveform);

    _emit(
      _state.copyWith(
        source: source,
        status: WavePlaybackStatus.loading,
        position: Duration.zero,
        bufferedPosition: Duration.zero,
        duration: Duration.zero,
        waveform: precomputed ?? const [],
        isExtractingWaveform: precomputed == null,
        errorMessage: null,
      ),
    );

    // Kick off waveform extraction concurrently when no precomputed peaks exist.
    if (precomputed == null) {
      unawaited(_extractWaveform(source, generation));
    }

    try {
      if (_engineActive) {
        await _halt(_engine.pause);
        if (_isDisposed || generation != _loadGeneration) return;
      }

      final loadedDuration = await _engine.load(source);
      if (_isDisposed || generation != _loadGeneration) return;

      if (_state.speed != 1.0) {
        await _engine.setSpeed(_state.speed);
      }
      if (_state.volume != 1.0) {
        await _engine.setVolume(_state.volume);
      }
      if (_state.loopMode != WaveLoopMode.off) {
        await _engine.setLoopMode(_state.loopMode);
      }
      if (_isDisposed || generation != _loadGeneration) return;

      _isLoadingSource = false;
      _emit(
        _state.copyWith(
          status: WavePlaybackStatus.ready,
          duration: loadedDuration ?? _engine.duration ?? _state.duration,
          errorMessage: null,
        ),
      );

      final startAt = _seekAfterLoad;
      if (startAt != null && !_isDisposed && generation == _loadGeneration) {
        await seek(startAt);
      }
      if (_playAfterLoad && generation == _loadGeneration) {
        await play();
      }
    } catch (error) {
      if (_isDisposed || generation != _loadGeneration) return;
      _isLoadingSource = false;
      _playRequested = _playRequested || _playAfterLoad;
      _fail(error);
    }
  }

  Future<void> _extractWaveform(WaveAudioSource source, int generation) async {
    try {
      final extracted = await _extractor.extract(
        source,
        targetSamples: _waveformSampleCount,
      );
      if (_isDisposed || generation != _loadGeneration) return;
      final safeWaveform = (extracted != null && extracted.isNotEmpty)
          ? extracted
          : DeterministicWaveformExtractor.generate(
              source.cacheKey,
              targetSamples: _waveformSampleCount,
            );
      _emit(
        _state.copyWith(
          waveform: safeWaveform,
          isExtractingWaveform: false,
        ),
      );
    } catch (_) {
      if (_isDisposed || generation != _loadGeneration) return;
      _emit(
        _state.copyWith(
          waveform: DeterministicWaveformExtractor.generate(
            source.cacheKey,
            targetSamples: _waveformSampleCount,
          ),
          isExtractingWaveform: false,
        ),
      );
    }
  }

  List<double>? _sanitizePrecomputed(List<double>? peaks) {
    if (peaks == null || peaks.isEmpty) return null;
    return List<double>.unmodifiable(
      peaks.map((v) => v.isFinite ? v.clamp(0.0, 1.0) : 0.0),
    );
  }

  /// Retries loading the most recently attempted [WaveAudioSource].
  ///
  /// If playback broke halfway through, it continues from where it stopped.
  Future<void> retry() async {
    final currentSource = _state.source;
    if (_isDisposed || currentSource == null) return;
    final resumeAt = _state.hasError ? _state.position : Duration.zero;
    final loading = load(
      currentSource,
      autoPlay: _state.hasError ? _failedWhilePlaying : _lastAutoPlay,
    );
    if (resumeAt > Duration.zero && _isLoadingSource) await seek(resumeAt);
    await loading;
  }

  /// Starts or resumes audio playback.
  ///
  /// Completes once playback has been requested, not when the track ends.
  /// While a source is loading, playback starts as soon as it is ready.
  /// Playback failures are reported through [state] and [onError].
  Future<void> play() async {
    if (_isDisposed || _state.hasError || _state.source == null) return;
    if (_isLoadingSource) {
      _playAfterLoad = true;
      return;
    }

    final command = ++_playbackCommand;
    _playRequested = true;
    await _coordinator.requestFocus(
      this,
      group: playbackGroup,
      exclusive: exclusivePlayback,
    );
    if (_isDisposed || command != _playbackCommand) return;

    final totalMs = _state.duration.inMilliseconds;
    if (_state.isCompleted ||
        (totalMs > 0 && _state.position.inMilliseconds >= totalMs)) {
      try {
        await _engine.seek(Duration.zero);
      } catch (_) {
        // `play()` below reports a broken engine.
      }
      if (_isDisposed || command != _playbackCommand) return;
      _emit(_state.copyWith(position: Duration.zero));
    }

    _emit(_state.copyWith(status: WavePlaybackStatus.playing));
    // A listener may have paused or switched tracks in response.
    if (_isDisposed || command != _playbackCommand) return;

    // Not awaited: engines such as just_audio complete this future only when
    // playback pauses or ends, which would block callers for the whole track.
    unawaited(_startEngine(command));
  }

  Future<void> _startEngine(int command) async {
    _engineActive = true;
    try {
      await _engine.play();
    } catch (error) {
      if (_isDisposed || command != _playbackCommand) return;
      _fail(error);
    }
  }

  /// Pauses audio playback.
  @override
  Future<void> pause() async {
    if (_isDisposed) return;
    _cancelPlayRequest();
    _playAfterLoad = false;
    _coordinator.releaseFocus(this, group: playbackGroup);
    if (_isLoadingSource) return;
    if (_state.isPlaying || _state.isBuffering) {
      _emit(_state.copyWith(status: WavePlaybackStatus.paused));
    }
    await _halt(_engine.pause);
  }

  /// Toggles between playing and paused states.
  Future<void> togglePlayPause() async {
    if (_isDisposed || _state.isLoading) return;
    if (_state.hasError) {
      await retry();
      return;
    }
    if (_state.isPlaying || (_state.isBuffering && _playRequested)) {
      await pause();
    } else {
      await play();
    }
  }

  /// Stops playback and resets the position to [Duration.zero].
  @override
  Future<void> stop() async {
    if (_isDisposed) return;
    _cancelPlayRequest();
    final command = _playbackCommand;
    _playAfterLoad = false;
    _failedWhilePlaying = false;
    _coordinator.releaseFocus(this, group: playbackGroup);
    if (_isLoadingSource) {
      // Let the load finish silently; stopping the engine would fail it.
      _seekAfterLoad = null;
      _emit(_state.copyWith(position: Duration.zero));
      return;
    }
    await _halt(_engine.stop);
    if (_isDisposed || command != _playbackCommand) return;
    _emit(
      _state.copyWith(
        status: _state.hasError
            ? null
            : _state.source == null
                ? WavePlaybackStatus.idle
                : WavePlaybackStatus.ready,
        position: Duration.zero,
      ),
    );
  }

  /// Seeks back to the start and immediately starts playback.
  Future<void> replay() async {
    if (_isDisposed || _state.source == null) return;
    await seek(Duration.zero);
    await play();
  }

  /// Seeks playback to [position] (clamped to `[Duration.zero, duration]`).
  Future<void> seek(Duration position) async {
    if (_isDisposed) return;
    final clamped = _clampPosition(position);
    if (_isLoadingSource) {
      _seekAfterLoad = clamped;
      _emit(_state.copyWith(position: clamped));
      return;
    }
    _activeSeekCount++;
    _emit(_state.copyWith(position: clamped));
    try {
      await _engine.seek(clamped);
    } finally {
      _activeSeekCount = _activeSeekCount > 0 ? _activeSeekCount - 1 : 0;
    }
  }

  /// Seeks playback to a normalized [percentage] between `0.0` and `1.0`.
  Future<void> seekToPercentage(double percentage) async {
    if (_isDisposed) return;
    final totalMs = _state.duration.inMilliseconds;
    if (totalMs <= 0) return;
    final targetMs = (totalMs * percentage.clamp(0.0, 1.0)).round();
    await seek(Duration(milliseconds: targetMs));
  }

  /// Seeks forward or backward relative to the current position by [delta].
  Future<void> seekBy(Duration delta) => seek(_state.position + delta);

  /// Marks the start of an interactive slider scrub so position stream updates
  /// do not fight the user's drag gesture.
  void beginScrub() {
    if (_isDisposed) return;
    _isScrubbing = true;
    _ignoreScrub = false;
  }

  /// Updates the displayed position during an interactive slider scrub.
  void updateScrub(Duration position) {
    if (_isDisposed || _ignoreScrub) return;
    _emit(_state.copyWith(position: _clampPosition(position)));
  }

  /// Ends an interactive scrub and commits the seek to the audio engine.
  Future<void> endScrub([Duration? finalPosition]) async {
    if (_isDisposed) return;
    if (_ignoreScrub) {
      _ignoreScrub = false;
      return;
    }
    final target = _clampPosition(finalPosition ?? _state.position);
    _isScrubbing = false;
    await seek(target);
  }

  /// Sets playback speed multiplier (clamped to `0.25..4.0`).
  Future<void> setSpeed(double speed) async {
    if (_isDisposed) return;
    final clamped = speed.clamp(0.25, 4.0);
    _emit(_state.copyWith(speed: clamped));
    await _engine.setSpeed(clamped);
  }

  /// Sets output volume (clamped to `0.0..1.0`).
  Future<void> setVolume(double volume) async {
    if (_isDisposed) return;
    final clamped = volume.clamp(0.0, 1.0);
    _emit(_state.copyWith(volume: clamped));
    await _engine.setVolume(clamped);
  }

  /// Sets the looping mode.
  Future<void> setLoopMode(WaveLoopMode mode) async {
    if (_isDisposed) return;
    _emit(_state.copyWith(loopMode: mode));
    await _engine.setLoopMode(mode);
  }

  Duration _clampPosition(Duration pos) {
    if (pos.isNegative) return Duration.zero;
    final maxDur = _state.duration;
    if (maxDur > Duration.zero && pos > maxDur) {
      return maxDur;
    }
    return pos;
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _loadGeneration++;
    _stallTimer?.cancel();
    _coordinator.unregister(this);
    unawaited(_positionSub?.cancel());
    unawaited(_bufferedSub?.cancel());
    unawaited(_durationSub?.cancel());
    unawaited(_statusSub?.cancel());
    if (_ownsEngine) {
      unawaited(_engine.dispose());
    } else if (_engineActive) {
      // The engine belongs to the caller, but nobody controls it any more.
      unawaited(_halt(_engine.pause));
    }
    super.dispose();
  }
}
