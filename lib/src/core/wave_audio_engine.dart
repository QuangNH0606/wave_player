import 'wave_audio_source.dart';

/// Playback lifecycle status of a [WaveAudioEngine] or controller.
enum WavePlaybackStatus {
  /// No audio source has been loaded yet.
  idle,

  /// An audio source is currently being loaded and initialized.
  loading,

  /// Audio playback is temporarily waiting for buffered data.
  buffering,

  /// The audio source is loaded and ready to play, not yet started.
  ready,

  /// Audio is actively playing.
  playing,

  /// Audio playback is paused.
  paused,

  /// Audio playback has reached the end of the track.
  completed,

  /// An error occurred while loading or playing audio.
  error,
}

/// Looping behavior for audio playback.
enum WaveLoopMode {
  /// Stops when the audio reaches the end.
  off,

  /// Repeats the current audio track indefinitely.
  one,
}

/// Abstract audio engine interface used by `WaveformPlayerController`.
///
/// The default implementation is `JustAudioEngine` (powered by `just_audio`,
/// supporting Android, iOS, Web, and macOS). To support additional platforms
/// (such as Windows or Linux via `media_kit` or `audioplayers`) or to mock
/// playback in unit and widget tests, implement this interface and pass it to
/// `WaveformPlayerController(engine: ...)`.
abstract interface class WaveAudioEngine {
  /// Stream of playback position updates.
  Stream<Duration> get positionStream;

  /// Stream of buffered position updates for network or progressive streams.
  Stream<Duration> get bufferedPositionStream;

  /// Stream of total duration updates.
  Stream<Duration?> get durationStream;

  /// Stream of [WavePlaybackStatus] transitions.
  Stream<WavePlaybackStatus> get statusStream;

  /// Most recent known playback position.
  Duration get position;

  /// Most recent known buffered position.
  Duration get bufferedPosition;

  /// Most recent known total duration, or `null` if unknown.
  Duration? get duration;

  /// Current playback speed multiplier (e.g. `1.0` for normal speed).
  double get speed;

  /// Current volume level between `0.0` (muted) and `1.0` (full).
  double get volume;

  /// Current loop mode.
  WaveLoopMode get loopMode;

  /// Loads [source] and returns its duration if immediately known.
  Future<Duration?> load(WaveAudioSource source);

  /// Starts or resumes playback.
  ///
  /// The returned future may complete immediately or only once playback stops;
  /// `WaveformPlayerController` never waits for it.
  Future<void> play();

  /// Pauses playback without resetting the playback position.
  Future<void> pause();

  /// Stops playback and resets internal playback state.
  Future<void> stop();

  /// Seeks playback to [position].
  Future<void> seek(Duration position);

  /// Sets playback speed multiplier (e.g. `0.5`, `1.0`, `1.5`, `2.0`).
  Future<void> setSpeed(double speed);

  /// Sets output volume between `0.0` and `1.0`.
  Future<void> setVolume(double volume);

  /// Sets the looping behavior to [mode].
  Future<void> setLoopMode(WaveLoopMode mode);

  /// Releases all underlying native and stream resources.
  Future<void> dispose();
}

/// Factory function that creates a fresh [WaveAudioEngine] instance.
typedef WaveAudioEngineFactory = WaveAudioEngine Function();
