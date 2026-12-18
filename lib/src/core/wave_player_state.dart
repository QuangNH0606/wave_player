import 'package:flutter/foundation.dart';

import 'wave_audio_engine.dart';
import 'wave_audio_source.dart';

/// Immutable snapshot of a `WaveformPlayerController`'s current state.
@immutable
class WavePlayerState {
  /// Creates a [WavePlayerState].
  const WavePlayerState({
    this.status = WavePlaybackStatus.idle,
    this.position = Duration.zero,
    this.bufferedPosition = Duration.zero,
    this.duration = Duration.zero,
    this.speed = 1.0,
    this.volume = 1.0,
    this.loopMode = WaveLoopMode.off,
    this.waveform = const [],
    this.isExtractingWaveform = false,
    this.errorMessage,
    this.source,
  });

  /// Current playback lifecycle status.
  final WavePlaybackStatus status;

  /// Current playback position.
  final Duration position;

  /// Furthest buffered position for streaming sources.
  final Duration bufferedPosition;

  /// Total duration of the loaded audio track.
  final Duration duration;

  /// Current playback speed multiplier (e.g. `1.0`, `1.5`, `2.0`).
  final double speed;

  /// Current output volume (`0.0` to `1.0`).
  final double volume;

  /// Current looping mode.
  final WaveLoopMode loopMode;

  /// Normalized waveform amplitudes in the `0.0..1.0` range.
  final List<double> waveform;

  /// Whether waveform amplitude extraction is currently in progress.
  final bool isExtractingWaveform;

  /// Human-readable error message when [status] is [WavePlaybackStatus.error].
  final String? errorMessage;

  /// Currently loaded [WaveAudioSource], if any.
  final WaveAudioSource? source;

  /// Whether audio is currently playing.
  bool get isPlaying => status == WavePlaybackStatus.playing;

  /// Whether the audio source is currently loading.
  bool get isLoading => status == WavePlaybackStatus.loading;

  /// Whether audio playback is currently buffering.
  bool get isBuffering => status == WavePlaybackStatus.buffering;

  /// Whether playback is in an error state.
  bool get hasError => status == WavePlaybackStatus.error;

  /// Whether playback reached the end of the track.
  bool get isCompleted => status == WavePlaybackStatus.completed;

  /// Whether the track is loaded and ready for interaction.
  bool get isReady =>
      status == WavePlaybackStatus.ready ||
      status == WavePlaybackStatus.playing ||
      status == WavePlaybackStatus.paused ||
      status == WavePlaybackStatus.completed ||
      status == WavePlaybackStatus.buffering;

  /// Current playback progress as a ratio from `0.0` to `1.0`.
  double get progress {
    final totalMs = duration.inMilliseconds;
    if (totalMs <= 0) return 0.0;
    return (position.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  /// Current buffered progress as a ratio from `0.0` to `1.0`.
  double get bufferedProgress {
    final totalMs = duration.inMilliseconds;
    if (totalMs <= 0) return 0.0;
    return (bufferedPosition.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  /// Remaining playback time clamped at [Duration.zero].
  Duration get remaining {
    final diff = duration - position;
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Returns a copy of this state with selected fields replaced.
  WavePlayerState copyWith({
    WavePlaybackStatus? status,
    Duration? position,
    Duration? bufferedPosition,
    Duration? duration,
    double? speed,
    double? volume,
    WaveLoopMode? loopMode,
    List<double>? waveform,
    bool? isExtractingWaveform,
    Object? errorMessage = _sentinel,
    Object? source = _sentinel,
  }) {
    return WavePlayerState(
      status: status ?? this.status,
      position: position ?? this.position,
      bufferedPosition: bufferedPosition ?? this.bufferedPosition,
      duration: duration ?? this.duration,
      speed: speed ?? this.speed,
      volume: volume ?? this.volume,
      loopMode: loopMode ?? this.loopMode,
      waveform: waveform ?? this.waveform,
      isExtractingWaveform: isExtractingWaveform ?? this.isExtractingWaveform,
      errorMessage: identical(errorMessage, _sentinel)
          ? this.errorMessage
          : errorMessage as String?,
      source: identical(source, _sentinel)
          ? this.source
          : source as WaveAudioSource?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WavePlayerState &&
        other.status == status &&
        other.position == position &&
        other.bufferedPosition == bufferedPosition &&
        other.duration == duration &&
        other.speed == speed &&
        other.volume == volume &&
        other.loopMode == loopMode &&
        other.isExtractingWaveform == isExtractingWaveform &&
        other.errorMessage == errorMessage &&
        other.source == source &&
        listEquals(other.waveform, waveform);
  }

  @override
  int get hashCode => Object.hash(
        status,
        position,
        bufferedPosition,
        duration,
        speed,
        volume,
        loopMode,
        isExtractingWaveform,
        errorMessage,
        source,
        Object.hashAll(waveform),
      );
}

const Object _sentinel = Object();
