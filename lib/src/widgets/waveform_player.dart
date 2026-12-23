// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/wave_audio_coordinator.dart';
import '../core/wave_audio_engine.dart';
import '../core/wave_audio_source.dart';
import '../core/wave_player_state.dart';
import '../core/waveform_player_controller.dart';
import '../theme/wave_player_theme.dart';
import '../waveform/waveform_extractor.dart';
import '../waveform/waveform_resampler.dart';
import 'wave_duration_text.dart';
import 'wave_play_button.dart';
import 'wave_speed_button.dart';
import 'wave_vinyl_disc.dart';
import 'waveform_painter.dart';
import 'waveform_slider.dart';

/// Built-in layout presets for [WaveformPlayer].
enum WaveformPlayerLayout {
  /// Floating frosted Liquid Glass capsule pill: play button, waveform, duration, speed.
  compact,

  /// Apple Music / iOS 26 Liquid Glass card with frosted glass blur, specular
  /// rim highlight, artistic artwork squircle, full-width waveform, dual
  /// timestamps, and balanced transport bar.
  card,

  /// Authentic iOS 26 voice-message bubble with asymmetric tail corners and
  /// sleek inline metadata.
  chatBubble,

  /// Apple Music dark atmospheric Liquid Glass studio player with multi-tone
  /// ambient backdrop, luminous waveform, and frosted glass controls.
  studio,

  /// Collector audiophile vinyl turntable deck featuring a 120fps spinning
  /// [WaveVinylDisc], precision articulated tonearm tracking playback progress,
  /// full-width waveform scrubber, and balanced transport bar.
  vinyl,
}

/// Custom layout builder signature for [WaveformPlayer.builder].
typedef WaveformPlayerBuilder = Widget Function(
  BuildContext context,
  WaveformPlayerController controller,
  WavePlayerState state,
);

/// Complete, customizable, reactive audio waveform player widget.
///
/// Supports URL, Asset, File, and Bytes audio sources, precomputed waveforms,
/// real WAV/Web Audio extraction, external or internal
/// [WaveformPlayerController], 5 Apple Music / iOS 26 Liquid Glass & Vinyl
/// layout presets ([WaveformPlayerLayout]), 16 [WaveformStyle]s, and custom
/// [builder] layouts.
class WaveformPlayer extends StatefulWidget {
  /// Creates a [WaveformPlayer] from a [source] and/or an external [controller].
  const WaveformPlayer({
    super.key,
    this.source,
    this.controller,
    this.layout = WaveformPlayerLayout.compact,
    this.builder,
    this.title,
    this.subtitle,
    this.leading,
    this.isOutgoing = false,
    this.showSkipButtons,
    this.skipDuration = const Duration(seconds: 10),
    this.showLoopButton = false,
    this.enableLiveBreathing = true,
    this.vinylStyle = VinylDiscStyle.classicBlack,
    this.vinylLayoutStyle = VinylLayoutStyle.turntable,
    this.vinylSize,
    this.showTonearm = true,
    this.autoPlay = false,
    this.exclusivePlayback = true,
    this.playbackGroup = WaveAudioCoordinator.defaultGroup,
    this.engine,
    this.extractor,
    this.coordinator,
    this.waveformHeight = 38.0,
    this.waveformStyle = WaveformStyle.bars,
    this.resampleMode = WaveformResampleMode.peak,
    this.barWidth = 2.6,
    this.barSpacing = 2.6,
    this.barRadius = 2.0,
    this.minBarHeight = 3.0,
    this.thumbSize = 12.0,
    this.thumbShape = ThumbShape.verticalBar,
    this.activeColor,
    this.activeGradientColors,
    this.inactiveColor,
    this.bufferedColor,
    this.thumbColor,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.padding,
    this.showPlayButton = true,
    this.showDuration = true,
    this.durationDisplayMode = WaveDurationDisplayMode.elapsed,
    this.showSpeedButton = false,
    this.speedOptions = const [1.0, 1.25, 1.5, 2.0],
    this.showTooltip = true,
    this.enableHaptics = true,
    this.playButtonSize = 42.0,
    this.playButtonColor,
    this.playButtonIconColor,
    this.playIcon,
    this.pauseIcon,
    this.animatedIcon,
    this.iconSize,
    this.durationTextStyle,
    this.animationDuration = const Duration(milliseconds: 260),
    this.showGlow = true,
    this.glowColor,
    this.glowDuration = const Duration(milliseconds: 1200),
    this.glowRadiusFactor = 0.22,
    this.glowCount = 2,
    this.onPlayingChanged,
    this.onPositionChanged,
    this.onCompleted,
    this.onError,
  }) : assert(
          source != null || controller != null,
          'WaveformPlayer requires either a source or a controller.',
        );

  /// Creates a [WaveformPlayer] playing from a remote HTTP/HTTPS [url].
  WaveformPlayer.url(
    String url, {
    super.key,
    Map<String, String>? headers,
    List<double>? waveform,
    this.controller,
    this.layout = WaveformPlayerLayout.compact,
    this.builder,
    this.title,
    this.subtitle,
    this.leading,
    this.isOutgoing = false,
    this.showSkipButtons,
    this.skipDuration = const Duration(seconds: 10),
    this.showLoopButton = false,
    this.enableLiveBreathing = true,
    this.vinylStyle = VinylDiscStyle.classicBlack,
    this.vinylLayoutStyle = VinylLayoutStyle.turntable,
    this.vinylSize,
    this.showTonearm = true,
    this.autoPlay = false,
    this.exclusivePlayback = true,
    this.playbackGroup = WaveAudioCoordinator.defaultGroup,
    this.engine,
    this.extractor,
    this.coordinator,
    this.waveformHeight = 38.0,
    this.waveformStyle = WaveformStyle.bars,
    this.resampleMode = WaveformResampleMode.peak,
    this.barWidth = 2.6,
    this.barSpacing = 2.6,
    this.barRadius = 2.0,
    this.minBarHeight = 3.0,
    this.thumbSize = 12.0,
    this.thumbShape = ThumbShape.verticalBar,
    this.activeColor,
    this.activeGradientColors,
    this.inactiveColor,
    this.bufferedColor,
    this.thumbColor,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.padding,
    this.showPlayButton = true,
    this.showDuration = true,
    this.durationDisplayMode = WaveDurationDisplayMode.elapsed,
    this.showSpeedButton = false,
    this.speedOptions = const [1.0, 1.25, 1.5, 2.0],
    this.showTooltip = true,
    this.enableHaptics = true,
    this.playButtonSize = 42.0,
    this.playButtonColor,
    this.playButtonIconColor,
    this.playIcon,
    this.pauseIcon,
    this.animatedIcon,
    this.iconSize,
    this.durationTextStyle,
    this.animationDuration = const Duration(milliseconds: 260),
    this.showGlow = true,
    this.glowColor,
    this.glowDuration = const Duration(milliseconds: 1200),
    this.glowRadiusFactor = 0.22,
    this.glowCount = 2,
    this.onPlayingChanged,
    this.onPositionChanged,
    this.onCompleted,
    this.onError,
  }) : source = WaveAudioSource.url(
          url,
          headers: headers,
          waveform: waveform,
        );

  /// Creates a [WaveformPlayer] playing from a bundled Flutter asset.
  WaveformPlayer.asset(
    String assetPath, {
    super.key,
    String? package,
    List<double>? waveform,
    this.controller,
    this.layout = WaveformPlayerLayout.compact,
    this.builder,
    this.title,
    this.subtitle,
    this.leading,
    this.isOutgoing = false,
    this.showSkipButtons,
    this.skipDuration = const Duration(seconds: 10),
    this.showLoopButton = false,
    this.enableLiveBreathing = true,
    this.vinylStyle = VinylDiscStyle.classicBlack,
    this.vinylLayoutStyle = VinylLayoutStyle.turntable,
    this.vinylSize,
    this.showTonearm = true,
    this.autoPlay = false,
    this.exclusivePlayback = true,
    this.playbackGroup = WaveAudioCoordinator.defaultGroup,
    this.engine,
    this.extractor,
    this.coordinator,
    this.waveformHeight = 38.0,
    this.waveformStyle = WaveformStyle.bars,
    this.resampleMode = WaveformResampleMode.peak,
    this.barWidth = 2.6,
    this.barSpacing = 2.6,
    this.barRadius = 2.0,
    this.minBarHeight = 3.0,
    this.thumbSize = 12.0,
    this.thumbShape = ThumbShape.verticalBar,
    this.activeColor,
    this.activeGradientColors,
    this.inactiveColor,
    this.bufferedColor,
    this.thumbColor,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.padding,
    this.showPlayButton = true,
    this.showDuration = true,
    this.durationDisplayMode = WaveDurationDisplayMode.elapsed,
    this.showSpeedButton = false,
    this.speedOptions = const [1.0, 1.25, 1.5, 2.0],
    this.showTooltip = true,
    this.enableHaptics = true,
    this.playButtonSize = 42.0,
    this.playButtonColor,
    this.playButtonIconColor,
    this.playIcon,
    this.pauseIcon,
    this.animatedIcon,
    this.iconSize,
    this.durationTextStyle,
    this.animationDuration = const Duration(milliseconds: 260),
    this.showGlow = true,
    this.glowColor,
    this.glowDuration = const Duration(milliseconds: 1200),
    this.glowRadiusFactor = 0.22,
    this.glowCount = 2,
    this.onPlayingChanged,
    this.onPositionChanged,
    this.onCompleted,
    this.onError,
  }) : source = WaveAudioSource.asset(
          assetPath,
          package: package,
          waveform: waveform,
        );

  /// Creates a [WaveformPlayer] playing from a local filesystem path.
  WaveformPlayer.file(
    String filePath, {
    super.key,
    List<double>? waveform,
    this.controller,
    this.layout = WaveformPlayerLayout.compact,
    this.builder,
    this.title,
    this.subtitle,
    this.leading,
    this.isOutgoing = false,
    this.showSkipButtons,
    this.skipDuration = const Duration(seconds: 10),
    this.showLoopButton = false,
    this.enableLiveBreathing = true,
    this.vinylStyle = VinylDiscStyle.classicBlack,
    this.vinylLayoutStyle = VinylLayoutStyle.turntable,
    this.vinylSize,
    this.showTonearm = true,
    this.autoPlay = false,
    this.exclusivePlayback = true,
    this.playbackGroup = WaveAudioCoordinator.defaultGroup,
    this.engine,
    this.extractor,
    this.coordinator,
    this.waveformHeight = 38.0,
    this.waveformStyle = WaveformStyle.bars,
    this.resampleMode = WaveformResampleMode.peak,
    this.barWidth = 2.6,
    this.barSpacing = 2.6,
    this.barRadius = 2.0,
    this.minBarHeight = 3.0,
    this.thumbSize = 12.0,
    this.thumbShape = ThumbShape.verticalBar,
    this.activeColor,
    this.activeGradientColors,
    this.inactiveColor,
    this.bufferedColor,
    this.thumbColor,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.padding,
    this.showPlayButton = true,
    this.showDuration = true,
    this.durationDisplayMode = WaveDurationDisplayMode.elapsed,
    this.showSpeedButton = false,
    this.speedOptions = const [1.0, 1.25, 1.5, 2.0],
    this.showTooltip = true,
    this.enableHaptics = true,
    this.playButtonSize = 42.0,
    this.playButtonColor,
    this.playButtonIconColor,
    this.playIcon,
    this.pauseIcon,
    this.animatedIcon,
    this.iconSize,
    this.durationTextStyle,
    this.animationDuration = const Duration(milliseconds: 260),
    this.showGlow = true,
    this.glowColor,
    this.glowDuration = const Duration(milliseconds: 1200),
    this.glowRadiusFactor = 0.22,
    this.glowCount = 2,
    this.onPlayingChanged,
    this.onPositionChanged,
    this.onCompleted,
    this.onError,
  }) : source = WaveAudioSource.file(filePath, waveform: waveform);

  /// Creates a [WaveformPlayer] playing from raw in-memory audio [bytes].
  WaveformPlayer.bytes(
    Uint8List bytes, {
    super.key,
    String? mimeType,
    String? cacheKey,
    List<double>? waveform,
    this.controller,
    this.layout = WaveformPlayerLayout.compact,
    this.builder,
    this.title,
    this.subtitle,
    this.leading,
    this.isOutgoing = false,
    this.showSkipButtons,
    this.skipDuration = const Duration(seconds: 10),
    this.showLoopButton = false,
    this.enableLiveBreathing = true,
    this.vinylStyle = VinylDiscStyle.classicBlack,
    this.vinylLayoutStyle = VinylLayoutStyle.turntable,
    this.vinylSize,
    this.showTonearm = true,
    this.autoPlay = false,
    this.exclusivePlayback = true,
    this.playbackGroup = WaveAudioCoordinator.defaultGroup,
    this.engine,
    this.extractor,
    this.coordinator,
    this.waveformHeight = 38.0,
    this.waveformStyle = WaveformStyle.bars,
    this.resampleMode = WaveformResampleMode.peak,
    this.barWidth = 2.6,
    this.barSpacing = 2.6,
    this.barRadius = 2.0,
    this.minBarHeight = 3.0,
    this.thumbSize = 12.0,
    this.thumbShape = ThumbShape.verticalBar,
    this.activeColor,
    this.activeGradientColors,
    this.inactiveColor,
    this.bufferedColor,
    this.thumbColor,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.padding,
    this.showPlayButton = true,
    this.showDuration = true,
    this.durationDisplayMode = WaveDurationDisplayMode.elapsed,
    this.showSpeedButton = false,
    this.speedOptions = const [1.0, 1.25, 1.5, 2.0],
    this.showTooltip = true,
    this.enableHaptics = true,
    this.playButtonSize = 42.0,
    this.playButtonColor,
    this.playButtonIconColor,
    this.playIcon,
    this.pauseIcon,
    this.animatedIcon,
    this.iconSize,
    this.durationTextStyle,
    this.animationDuration = const Duration(milliseconds: 260),
    this.showGlow = true,
    this.glowColor,
    this.glowDuration = const Duration(milliseconds: 1200),
    this.glowRadiusFactor = 0.22,
    this.glowCount = 2,
    this.onPlayingChanged,
    this.onPositionChanged,
    this.onCompleted,
    this.onError,
  }) : source = WaveAudioSource.bytes(
          bytes,
          mimeType: mimeType,
          cacheKey: cacheKey,
          waveform: waveform,
        );

  /// Creates a [WaveformPlayer] driven entirely by an external [controller].
  const WaveformPlayer.controller(
    WaveformPlayerController this.controller, {
    super.key,
    this.layout = WaveformPlayerLayout.compact,
    this.builder,
    this.title,
    this.subtitle,
    this.leading,
    this.isOutgoing = false,
    this.showSkipButtons,
    this.skipDuration = const Duration(seconds: 10),
    this.showLoopButton = false,
    this.enableLiveBreathing = true,
    this.vinylStyle = VinylDiscStyle.classicBlack,
    this.vinylLayoutStyle = VinylLayoutStyle.turntable,
    this.vinylSize,
    this.showTonearm = true,
    this.waveformHeight = 38.0,
    this.waveformStyle = WaveformStyle.bars,
    this.resampleMode = WaveformResampleMode.peak,
    this.barWidth = 2.6,
    this.barSpacing = 2.6,
    this.barRadius = 2.0,
    this.minBarHeight = 3.0,
    this.thumbSize = 12.0,
    this.thumbShape = ThumbShape.verticalBar,
    this.activeColor,
    this.activeGradientColors,
    this.inactiveColor,
    this.bufferedColor,
    this.thumbColor,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.padding,
    this.showPlayButton = true,
    this.showDuration = true,
    this.durationDisplayMode = WaveDurationDisplayMode.elapsed,
    this.showSpeedButton = false,
    this.speedOptions = const [1.0, 1.25, 1.5, 2.0],
    this.showTooltip = true,
    this.enableHaptics = true,
    this.playButtonSize = 42.0,
    this.playButtonColor,
    this.playButtonIconColor,
    this.playIcon,
    this.pauseIcon,
    this.animatedIcon,
    this.iconSize,
    this.durationTextStyle,
    this.animationDuration = const Duration(milliseconds: 260),
    this.showGlow = true,
    this.glowColor,
    this.glowDuration = const Duration(milliseconds: 1200),
    this.glowRadiusFactor = 0.22,
    this.glowCount = 2,
    this.onPlayingChanged,
    this.onPositionChanged,
    this.onCompleted,
    this.onError,
  })  : source = null,
        autoPlay = false,
        exclusivePlayback = true,
        playbackGroup = WaveAudioCoordinator.defaultGroup,
        engine = null,
        extractor = null,
        coordinator = null;

  /// Audio source to load and play.
  final WaveAudioSource? source;

  /// Optional external [WaveformPlayerController].
  final WaveformPlayerController? controller;

  /// Built-in visual layout preset (ignored when [builder] is supplied).
  final WaveformPlayerLayout layout;

  /// Optional builder for completely custom player UIs.
  final WaveformPlayerBuilder? builder;

  /// Optional track title displayed in `card` and `studio`.
  final String? title;

  /// Optional subtitle or artist text displayed in `card` and `studio`.
  final String? subtitle;

  /// Optional artwork or avatar widget rendered in the header of `card` / `studio`.
  final Widget? leading;

  /// Aligns the chat bubble tail to bottom-right (`true`) or bottom-left (`false`).
  final bool isOutgoing;

  /// Whether to render skip-backward and skip-forward buttons in `card` / `studio`.
  final bool? showSkipButtons;

  /// Interval jumped by the skip controls.
  final Duration skipDuration;

  /// Whether to render a loop-one toggle button in card/studio transport rows.
  final bool showLoopButton;

  /// Whether to animate subtle organic wave motion while playing.
  final bool enableLiveBreathing;

  /// Collector vinyl pressing visual style used by [WaveformPlayerLayout.vinyl].
  final VinylDiscStyle vinylStyle;

  /// Responsive form-factor variant for [WaveformPlayerLayout.vinyl]
  /// (`turntable`, `square`, `horizontal`, or `miniBar`).
  final VinylLayoutStyle vinylLayoutStyle;

  /// Optional preferred platter diameter in logical pixels for
  /// [WaveformPlayerLayout.vinyl]. When `null` (default), platter size adapts
  /// automatically to available layout constraints.
  final double? vinylSize;

  /// Whether to show the articulated tonearm in [WaveformPlayerLayout.vinyl].
  final bool showTonearm;

  /// Whether playback starts automatically once [source] finishes loading.
  final bool autoPlay;

  /// Whether starting playback pauses other players in [playbackGroup].
  final bool exclusivePlayback;

  /// Playback coordination group name for [WaveAudioCoordinator].
  final String playbackGroup;

  /// Optional custom [WaveAudioEngine].
  final WaveAudioEngine? engine;

  /// Optional custom [WaveformExtractor].
  final WaveformExtractor? extractor;

  /// Optional custom [WaveAudioCoordinator].
  final WaveAudioCoordinator? coordinator;

  /// Height of the waveform area in logical pixels.
  final double waveformHeight;

  /// Visual style of the waveform bars or curve.
  final WaveformStyle waveformStyle;

  /// Aggregation mode when resampling waveform samples to fit available width.
  final WaveformResampleMode resampleMode;

  /// Width of each waveform bar.
  final double barWidth;

  /// Spacing between adjacent waveform bars.
  final double barSpacing;

  /// Corner radius of each waveform bar.
  final double barRadius;

  /// Minimum rendered bar height in logical pixels.
  final double minBarHeight;

  /// Size of the draggable thumb.
  final double thumbSize;

  /// Shape of the draggable thumb.
  final ThumbShape thumbShape;

  /// Override color for the played portion of the waveform.
  final Color? activeColor;

  /// Optional multi-stop horizontal gradient colors for the played portion of
  /// the waveform.
  final List<Color>? activeGradientColors;

  /// Override color for the unplayed portion of the waveform.
  final Color? inactiveColor;

  /// Override color for the buffered portion of the waveform.
  final Color? bufferedColor;

  /// Override color for the draggable thumb.
  final Color? thumbColor;

  /// Override background color of the player container.
  final Color? backgroundColor;

  /// Override border color of the player container.
  final Color? borderColor;

  /// Override border radius of the player container.
  final double? borderRadius;

  /// Override internal container padding.
  final EdgeInsetsGeometry? padding;

  /// Whether to show the circular play/pause/retry button.
  final bool showPlayButton;

  /// Whether to show the duration label.
  final bool showDuration;

  /// Formatting mode for the duration label.
  final WaveDurationDisplayMode durationDisplayMode;

  /// Whether to show the interactive playback speed pill button.
  final bool showSpeedButton;

  /// Speed multipliers cycled by [WaveSpeedButton].
  final List<double> speedOptions;

  /// Whether to show floating timestamp tooltips on hover and drag.
  final bool showTooltip;

  /// Whether to trigger subtle haptics on seek interactions.
  final bool enableHaptics;

  /// Diameter of the circular play/pause button.
  final double playButtonSize;

  /// Override background color of the play/pause button.
  final Color? playButtonColor;

  /// Override foreground icon color of the play/pause button.
  final Color? playButtonIconColor;

  /// Optional custom widget displayed when paused.
  final Widget? playIcon;

  /// Optional custom widget displayed when playing.
  final Widget? pauseIcon;

  /// Optional [AnimatedIconData] override.
  final AnimatedIconData? animatedIcon;

  /// Optional override size for the play/pause icon.
  final double? iconSize;

  /// Optional override text style for duration labels.
  final TextStyle? durationTextStyle;

  /// Duration used for waveform entrance and control transition animations.
  final Duration animationDuration;

  /// Whether to animate concentric glow rings behind the play button.
  final bool showGlow;

  /// Override glow ring color.
  final Color? glowColor;

  /// Duration of one glow cycle.
  final Duration glowDuration;

  /// Glow expansion multiplier relative to play button radius.
  final double glowRadiusFactor;

  /// Number of expanding glow rings.
  final int glowCount;

  /// Called whenever playing state changes.
  final ValueChanged<bool>? onPlayingChanged;

  /// Called whenever playback position changes.
  final ValueChanged<Duration>? onPositionChanged;

  /// Called when audio reaches the end of the track.
  final VoidCallback? onCompleted;

  /// Called when loading or playback fails.
  final ValueChanged<String>? onError;

  @override
  State<WaveformPlayer> createState() => _WaveformPlayerState();
}

class _WaveformPlayerState extends State<WaveformPlayer>
    with SingleTickerProviderStateMixin {
  WaveformPlayerController? _internalController;
  late final AnimationController _entranceController;
  late final CurvedAnimation _entranceAnimation;

  WavePlayerState? _previousState;
  bool _hasAnimatedWaveform = false;
  double _volumeBeforeMute = 1.0;
  bool _isScrubbing = false;

  WaveformPlayerController get _effectiveController =>
      widget.controller ?? _internalController!;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );
    _entranceAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );

    _setupController();
  }

  void _setupController() {
    if (widget.controller == null) {
      _internalController = WaveformPlayerController(
        initialSource: widget.source,
        autoPlay: widget.autoPlay,
        exclusivePlayback: widget.exclusivePlayback,
        playbackGroup: widget.playbackGroup,
        engine: widget.engine,
        extractor: widget.extractor,
        coordinator: widget.coordinator,
      );
    } else if (widget.source != null &&
        widget.controller!.state.source != widget.source) {
      _scheduleLoad(widget.source!);
    }

    _previousState = _effectiveController.state;
    _effectiveController.addListener(_handleControllerChanged);

    if (_effectiveController.waveform.isNotEmpty) {
      _hasAnimatedWaveform = true;
      _entranceController.value = 1.0;
    }
  }

  /// Loads [source] right after the current build.
  ///
  /// `load()` notifies listeners synchronously, and a listener outside this
  /// widget must not call `setState` while the tree is being built.
  void _scheduleLoad(WaveAudioSource source) {
    final controller = _effectiveController;
    scheduleMicrotask(() {
      if (!mounted ||
          !identical(controller, _effectiveController) ||
          widget.source != source) {
        return;
      }
      unawaited(controller.load(source, autoPlay: widget.autoPlay));
    });
  }

  void _handleControllerChanged() {
    if (!mounted) return;
    final prev = _previousState;
    final next = _effectiveController.state;
    _previousState = next;

    // Position ticks (up to 60 per second) only refresh the parts wrapped in
    // [_live]; rebuild the whole layout for everything else.
    if (widget.builder == null &&
        (prev == null ||
            prev.copyWith(
                  position: next.position,
                  bufferedPosition: next.bufferedPosition,
                ) !=
                next)) {
      setState(() {});
    }

    if (!_hasAnimatedWaveform && next.waveform.isNotEmpty) {
      _hasAnimatedWaveform = true;
      unawaited(_entranceController.forward(from: 0.0));
    } else if (next.waveform.isEmpty && _hasAnimatedWaveform) {
      _hasAnimatedWaveform = false;
      _entranceController.value = 0.0;
    }

    if (prev != null) {
      if (prev.isPlaying != next.isPlaying) {
        widget.onPlayingChanged?.call(next.isPlaying);
      }
      if (prev.position != next.position) {
        widget.onPositionChanged?.call(next.position);
      }
      if (!prev.isCompleted && next.isCompleted) {
        widget.onCompleted?.call();
      }
      if (!prev.hasError && next.hasError && next.errorMessage != null) {
        widget.onError?.call(next.errorMessage!);
      }
    }
  }

  /// Ends a scrub whose slider is going away before the finger was lifted, so
  /// a shared [controller] does not stay frozen at the dragged position.
  void _finishScrub(WaveformPlayerController controller) {
    // A custom builder wires its slider to the controller directly.
    final viaBuilder = widget.builder != null && controller.isScrubbing;
    if (!_isScrubbing && !viaBuilder) return;
    _isScrubbing = false;
    scheduleMicrotask(() {
      // The slider of a custom builder may have ended it by now.
      if (controller.isScrubbing) controller.endScrub().ignore();
    });
  }

  @override
  void didUpdateWidget(covariant WaveformPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.controller != oldWidget.controller ||
        widget.layout != oldWidget.layout) {
      final previous = oldWidget.controller ?? _internalController;
      if (previous != null) _finishScrub(previous);
    }

    if (widget.animationDuration != oldWidget.animationDuration) {
      _entranceController.duration = widget.animationDuration;
    }

    if (widget.controller != oldWidget.controller) {
      (oldWidget.controller ?? _internalController)
          ?.removeListener(_handleControllerChanged);
      if (oldWidget.controller == null && widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      }
      _hasAnimatedWaveform = false;
      _setupController();
      return;
    }

    if (widget.source != null && widget.source != oldWidget.source) {
      _hasAnimatedWaveform = false;
      _entranceController.value = 0.0;
      _scheduleLoad(widget.source!);
    }
  }

  @override
  void dispose() {
    _effectiveController.removeListener(_handleControllerChanged);
    _finishScrub(_effectiveController);
    _internalController?.dispose();
    _entranceAnimation.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _effectiveController;

    final customBuilder = widget.builder;
    if (customBuilder != null) {
      return ValueListenableBuilder<WavePlayerState>(
        valueListenable: controller,
        builder: (context, state, _) =>
            customBuilder(context, controller, state),
      );
    }

    final state = controller.state;
    final theme = WavePlayerTheme.of(context);
    return switch (widget.layout) {
      WaveformPlayerLayout.compact =>
        _buildCompactLayout(context, theme, controller, state),
      WaveformPlayerLayout.card =>
        _buildCardLayout(context, theme, controller, state),
      WaveformPlayerLayout.chatBubble =>
        _buildChatBubbleLayout(context, theme, controller, state),
      WaveformPlayerLayout.studio =>
        _buildStudioLayout(context, theme, controller, state),
      WaveformPlayerLayout.vinyl =>
        _buildVinylLayout(context, theme, controller, state),
    };
  }

  /// Rebuilds only [builder] on every state change, including position ticks.
  Widget _live(Widget Function(WavePlayerState state) builder) {
    return ValueListenableBuilder<WavePlayerState>(
      valueListenable: _effectiveController,
      builder: (_, state, __) => builder(state),
    );
  }

  IconData _skipIcon({required bool forward}) {
    return switch (widget.skipDuration.inSeconds) {
      5 => forward ? Icons.forward_5_rounded : Icons.replay_5_rounded,
      10 => forward ? Icons.forward_10_rounded : Icons.replay_10_rounded,
      30 => forward ? Icons.forward_30_rounded : Icons.replay_30_rounded,
      _ => forward ? Icons.fast_forward_rounded : Icons.fast_rewind_rounded,
    };
  }

  // ---------------------------------------------------------------------------
  // 1. iOS 26 Liquid Glass Compact Capsule
  // ---------------------------------------------------------------------------

  Widget _buildCompactLayout(
    BuildContext context,
    WavePlayerTheme theme,
    WaveformPlayerController controller,
    WavePlayerState state,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = widget.borderRadius ?? 999.0;
    final bg = widget.backgroundColor ??
        (isDark ? const Color(0xFF151722) : const Color(0xFFFFFFFF));

    return Container(
      padding: widget.padding ??
          const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: widget.borderColor ??
              (isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : const Color(0xFFE6E8F0)),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.06),
            blurRadius: 18,
            spreadRadius: -4,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        spacing: 11,
        children: [
          if (widget.showPlayButton)
            _buildPlayButton(
              controller,
              state,
              sizeOverride: widget.playButtonSize,
            ),
          Expanded(child: _buildWaveformArea(theme, controller, state)),
          if (widget.showDuration)
            _live(
              (state) => WaveDurationText(
                position: state.position,
                duration: state.duration,
                mode: widget.durationDisplayMode,
                style: widget.durationTextStyle ??
                    TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: theme.secondaryTextColor,
                    ),
                isLoading: state.isLoading,
              ),
            ),
          if (widget.showSpeedButton)
            WaveSpeedButton(
              speed: state.speed,
              speeds: widget.speedOptions,
              compact: true,
              onSpeedChanged: (s) => controller.setSpeed(s).ignore(),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Apple Music / iOS 26 Liquid Glass Card
  // ---------------------------------------------------------------------------

  Widget _buildCardLayout(
    BuildContext context,
    WavePlayerTheme theme,
    WaveformPlayerController controller,
    WavePlayerState state,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = widget.borderRadius ?? 26.0;
    final accent = widget.activeColor ?? theme.activeWaveformColor;
    final showSkips = widget.showSkipButtons ?? true;

    final glassFill = widget.backgroundColor ??
        (isDark ? const Color(0xFF141621) : const Color(0xFFFFFFFF));

    return Container(
      padding: widget.padding ?? const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: glassFill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: widget.borderColor ??
              (isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : const Color(0xFFE6E8F0)),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.06),
            blurRadius: 22,
            spreadRadius: -4,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.title != null ||
              widget.subtitle != null ||
              widget.leading != null) ...[
            _buildHeaderRow(
              theme: theme,
              accent: accent,
              titleColor: theme.textColor,
              subtitleColor: theme.secondaryTextColor,
              controller: controller,
              state: state,
              isDarkSurface: isDark,
            ),
            const SizedBox(height: 16),
          ],
          _buildWaveformArea(theme, controller, state),
          if (widget.showDuration) ...[
            const SizedBox(height: 6),
            _buildDualTimestampRow(
              state: state,
              textColor: theme.secondaryTextColor,
            ),
          ],
          if (widget.showPlayButton || showSkips || widget.showLoopButton) ...[
            const SizedBox(height: 10),
            _buildTransportRow(
              controller: controller,
              state: state,
              iconColor: theme.textColor,
              accent: accent,
              showSkips: showSkips,
              showSpeedInTransport: widget.showSpeedButton &&
                  widget.title == null &&
                  widget.subtitle == null &&
                  widget.leading == null,
              isDarkSurface: isDark,
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. iOS 26 Voice Chat Bubble
  // ---------------------------------------------------------------------------

  Widget _buildChatBubbleLayout(
    BuildContext context,
    WavePlayerTheme theme,
    WaveformPlayerController controller,
    WavePlayerState state,
  ) {
    final r = widget.borderRadius ?? 20.0;
    const tail = Radius.circular(6);
    final corner = Radius.circular(r);
    final bubbleRadius = widget.isOutgoing
        ? BorderRadius.only(
            topLeft: corner,
            topRight: corner,
            bottomLeft: corner,
            bottomRight: tail,
          )
        : BorderRadius.only(
            topLeft: corner,
            topRight: corner,
            bottomRight: corner,
            bottomLeft: tail,
          );

    final baseBg = widget.backgroundColor ?? theme.backgroundColor;
    final topBg = Color.lerp(baseBg, Colors.white, 0.10) ?? baseBg;

    return Container(
      padding: widget.padding ?? const EdgeInsets.fromLTRB(10, 9, 13, 9),
      decoration: BoxDecoration(
        borderRadius: bubbleRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topBg, baseBg],
        ),
        border: widget.borderColor != null
            ? Border.all(color: widget.borderColor!, width: 0.9)
            : null,
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(alpha: widget.isOutgoing ? 0.12 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 10,
        children: [
          if (widget.showPlayButton)
            _buildPlayButton(
              controller,
              state,
              sizeOverride: widget.playButtonSize,
            ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildWaveformArea(theme, controller, state),
                if (widget.showDuration || widget.showSpeedButton) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (widget.showDuration)
                        _live(
                          (state) => WaveDurationText(
                            position: state.position,
                            duration: state.duration,
                            mode: widget.durationDisplayMode,
                            style: widget.durationTextStyle ??
                                TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: theme.secondaryTextColor,
                                ),
                            isLoading: state.isLoading,
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      if (widget.showSpeedButton)
                        WaveSpeedButton(
                          speed: state.speed,
                          speeds: widget.speedOptions,
                          compact: true,
                          backgroundColor:
                              theme.activeWaveformColor.withValues(alpha: 0.14),
                          foregroundColor: theme.activeWaveformColor,
                          onSpeedChanged: (s) =>
                              controller.setSpeed(s).ignore(),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Apple Music Dark Atmospheric Liquid Glass Studio
  // ---------------------------------------------------------------------------

  Widget _buildStudioLayout(
    BuildContext context,
    WavePlayerTheme theme,
    WaveformPlayerController controller,
    WavePlayerState state,
  ) {
    final radius = widget.borderRadius ?? 26.0;
    final accent = widget.activeColor ?? const Color(0xFFFF375F);
    final hsl = HSLColor.fromColor(accent);
    final companion = hsl
        .withHue((hsl.hue + 48) % 360)
        .withSaturation(math.min(1.0, hsl.saturation))
        .toColor();
    final baseDark = widget.backgroundColor ?? const Color(0xFF10121E);
    final showSkips = widget.showSkipButtons ?? true;

    final studioTheme = theme.copyWith(
      activeWaveformColor: accent,
      inactiveWaveformColor: Colors.white.withValues(alpha: 0.22),
      bufferedWaveformColor: Colors.white.withValues(alpha: 0.34),
      thumbColor: Colors.white,
      thumbCenterColor: accent,
      playButtonColor: Colors.white.withValues(alpha: 0.18),
      playButtonIconColor: Colors.white,
      glowColor: accent,
      backgroundColor: Colors.white.withValues(alpha: 0.10),
      surfaceColor: baseDark,
      borderColor: Colors.white.withValues(alpha: 0.16),
      textColor: Colors.white,
      secondaryTextColor: Colors.white.withValues(alpha: 0.68),
      tooltipBackgroundColor: Colors.white.withValues(alpha: 0.94),
      tooltipTextColor: const Color(0xFF10121E),
    );

    return WavePlayerThemeScope(
      theme: studioTheme,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.22),
              blurRadius: 34,
              spreadRadius: -10,
              offset: const Offset(0, 16),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.32),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(
            children: [
              // Deep Apple Music atmospheric mesh backdrop.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(baseDark, accent, 0.26) ?? baseDark,
                        baseDark,
                        Color.lerp(baseDark, companion, 0.24) ?? baseDark,
                      ],
                    ),
                  ),
                ),
              ),
              // Soft top-left glass light bloom.
              Positioned(
                top: -60,
                left: -40,
                child: IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accent.withValues(alpha: 0.34),
                          accent.withValues(alpha: 0.08),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Soft bottom-right companion color bloom.
              Positioned(
                bottom: -70,
                right: -30,
                child: IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          companion.withValues(alpha: 0.28),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Specular frosted glass overlay + foreground content.
              Container(
                padding:
                    widget.padding ?? const EdgeInsets.fromLTRB(18, 18, 18, 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: widget.borderColor ??
                        Colors.white.withValues(alpha: 0.16),
                    width: 1.0,
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.01),
                    ],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.title != null ||
                        widget.subtitle != null ||
                        widget.leading != null) ...[
                      _buildHeaderRow(
                        theme: studioTheme,
                        accent: accent,
                        titleColor: Colors.white,
                        subtitleColor: Colors.white.withValues(alpha: 0.68),
                        controller: controller,
                        state: state,
                        isDarkSurface: true,
                      ),
                      const SizedBox(height: 16),
                    ],
                    _buildWaveformArea(studioTheme, controller, state),
                    if (widget.showDuration) ...[
                      const SizedBox(height: 6),
                      _buildDualTimestampRow(
                        state: state,
                        textColor: Colors.white.withValues(alpha: 0.68),
                      ),
                    ],
                    if (widget.showPlayButton ||
                        showSkips ||
                        widget.showLoopButton) ...[
                      const SizedBox(height: 10),
                      _buildTransportRow(
                        controller: controller,
                        state: state,
                        iconColor: Colors.white,
                        accent: accent,
                        showSkips: showSkips,
                        showSpeedInTransport: widget.showSpeedButton &&
                            widget.title == null &&
                            widget.subtitle == null &&
                            widget.leading == null,
                        isDarkSurface: true,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. Audiophile Collector Vinyl Deck (4 Responsive Form Factors!)
  // ---------------------------------------------------------------------------

  Widget _buildVinylLayout(
    BuildContext context,
    WavePlayerTheme theme,
    WaveformPlayerController controller,
    WavePlayerState state,
  ) {
    final isDarkApp = Theme.of(context).brightness == Brightness.dark;
    final useLightPlinth =
        widget.vinylStyle == VinylDiscStyle.liquidGlass && !isDarkApp;
    final defaultRadius = switch (widget.vinylLayoutStyle) {
      VinylLayoutStyle.turntable => 28.0,
      VinylLayoutStyle.square => 24.0,
      VinylLayoutStyle.horizontal => 24.0,
      VinylLayoutStyle.miniBar => 20.0,
    };
    final radius = widget.borderRadius ?? defaultRadius;

    final (Color defaultAccent, Color plinthBase, Color ambientGlow) =
        switch (widget.vinylStyle) {
      VinylDiscStyle.classicBlack => (
          const Color(0xFFFA2D48),
          const Color(0xFF12131A),
          const Color(0xFFFA2D48),
        ),
      VinylDiscStyle.liquidGlass => (
          const Color(0xFF6366F1),
          useLightPlinth ? const Color(0xFFF6F8FD) : const Color(0xFF131626),
          const Color(0xFF38BDF8),
        ),
      VinylDiscStyle.amberGold => (
          const Color(0xFFF5B73B),
          const Color(0xFF17120C),
          const Color(0xFFD98A1C),
        ),
      VinylDiscStyle.emeraldSmoke => (
          const Color(0xFF10B981),
          const Color(0xFF0B1612),
          const Color(0xFF10B981),
        ),
      VinylDiscStyle.rosePearl => (
          const Color(0xFFEC4899),
          const Color(0xFF1A1018),
          const Color(0xFFEC4899),
        ),
      VinylDiscStyle.holographic => (
          const Color(0xFF38BDF8),
          const Color(0xFF0D1020),
          const Color(0xFF818CF8),
        ),
    };

    final accent = widget.activeColor ?? defaultAccent;
    final baseSurface = widget.backgroundColor ?? plinthBase;
    final isDarkPlinth = !useLightPlinth;

    final deckTheme = isDarkPlinth
        ? theme.copyWith(
            activeWaveformColor: accent,
            inactiveWaveformColor: Colors.white.withValues(alpha: 0.24),
            bufferedWaveformColor: Colors.white.withValues(alpha: 0.36),
            thumbColor: Colors.white,
            thumbCenterColor: accent,
            playButtonColor: accent,
            playButtonIconColor: accent.computeLuminance() > 0.65
                ? const Color(0xFF14120E)
                : Colors.white,
            glowColor: accent,
            textColor: Colors.white,
            secondaryTextColor: Colors.white.withValues(alpha: 0.66),
            tooltipBackgroundColor: Colors.white.withValues(alpha: 0.94),
            tooltipTextColor: const Color(0xFF12131A),
          )
        : theme.copyWith(
            activeWaveformColor: accent,
            inactiveWaveformColor:
                const Color(0xFF1D1D1F).withValues(alpha: 0.20),
            bufferedWaveformColor:
                const Color(0xFF1D1D1F).withValues(alpha: 0.32),
            playButtonColor: accent,
            playButtonIconColor: Colors.white,
          );

    final titleColor = isDarkPlinth ? Colors.white : const Color(0xFF1D1D1F);
    final subtitleColor = isDarkPlinth
        ? Colors.white.withValues(alpha: 0.66)
        : const Color(0xFF6E6E73);

    Widget wrapPlinth({required Widget child, EdgeInsetsGeometry? padding}) {
      return WavePlayerThemeScope(
        theme: deckTheme,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color:
                    ambientGlow.withValues(alpha: isDarkPlinth ? 0.20 : 0.12),
                blurRadius: 30,
                spreadRadius: -10,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color:
                    Colors.black.withValues(alpha: isDarkPlinth ? 0.32 : 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDarkPlinth
                            ? [
                                Color.lerp(baseSurface, ambientGlow, 0.16) ??
                                    baseSurface,
                                baseSurface,
                                Color.lerp(baseSurface, Colors.black, 0.28) ??
                                    baseSurface,
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.96),
                                const Color(0xFFF3F6FC),
                                Color.lerp(const Color(0xFFF3F6FC), accent,
                                        0.06) ??
                                    const Color(0xFFF3F6FC),
                              ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -50,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 240,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              ambientGlow.withValues(
                                alpha: isDarkPlinth ? 0.24 : 0.13,
                              ),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: widget.padding ?? padding,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(
                      color: widget.borderColor ??
                          (isDarkPlinth
                              ? Colors.white.withValues(alpha: 0.14)
                              : Colors.white),
                      width: 1.0,
                    ),
                  ),
                  child: child,
                ),
              ],
            ),
          ),
        ),
      );
    }

    switch (widget.vinylLayoutStyle) {
      case VinylLayoutStyle.turntable:
        return _buildResponsiveVinylTurntable(
          wrapPlinth: wrapPlinth,
          deckTheme: deckTheme,
          controller: controller,
          state: state,
          accent: accent,
          titleColor: titleColor,
          subtitleColor: subtitleColor,
          isDarkPlinth: isDarkPlinth,
        );
      case VinylLayoutStyle.square:
        return _buildResponsiveVinylSquare(
          wrapPlinth: wrapPlinth,
          deckTheme: deckTheme,
          controller: controller,
          state: state,
          accent: accent,
          titleColor: titleColor,
          subtitleColor: subtitleColor,
          isDarkPlinth: isDarkPlinth,
        );
      case VinylLayoutStyle.horizontal:
        return _buildResponsiveVinylHorizontal(
          wrapPlinth: wrapPlinth,
          deckTheme: deckTheme,
          controller: controller,
          state: state,
          accent: accent,
          titleColor: titleColor,
          subtitleColor: subtitleColor,
          isDarkPlinth: isDarkPlinth,
        );
      case VinylLayoutStyle.miniBar:
        return _buildResponsiveVinylMiniBar(
          wrapPlinth: wrapPlinth,
          deckTheme: deckTheme,
          controller: controller,
          state: state,
          accent: accent,
          titleColor: titleColor,
          subtitleColor: subtitleColor,
          isDarkPlinth: isDarkPlinth,
        );
    }
  }

  /// 5a. Full Responsive Vertical Audiophile Turntable Deck.
  Widget _buildResponsiveVinylTurntable({
    required Widget Function(
            {required Widget child, EdgeInsetsGeometry? padding})
        wrapPlinth,
    required WavePlayerTheme deckTheme,
    required WaveformPlayerController controller,
    required WavePlayerState state,
    required Color accent,
    required Color titleColor,
    required Color subtitleColor,
    required bool isDarkPlinth,
  }) {
    final showSkips = widget.showSkipButtons ?? true;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.hasBoundedWidth ? constraints.maxWidth : 340.0;
        final isTight = maxW < 260;
        final padH = isTight ? 12.0 : 18.0;
        final padTop = isTight ? 14.0 : 20.0;
        final padBot = isTight ? 10.0 : 14.0;
        final innerW = math.max(110.0, maxW - padH * 2);

        // Scale platter fluidly with container width (and height if bounded).
        final armFactor = widget.showTonearm ? 1.28 : 1.0;
        var autoDisc = (innerW / armFactor).clamp(96.0, 224.0);
        if (widget.vinylSize != null) {
          autoDisc = math.min(widget.vinylSize!, autoDisc);
        }
        if (constraints.hasBoundedHeight && constraints.maxHeight.isFinite) {
          final maxDiscForH =
              math.max(72.0, constraints.maxHeight - (isTight ? 165.0 : 210.0));
          autoDisc = math.min(autoDisc, maxDiscForH);
        }

        return wrapPlinth(
          padding: EdgeInsets.fromLTRB(padH, padTop, padH, padBot),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: _live(
                  (state) => WaveVinylDisc(
                    isPlaying: state.isPlaying,
                    progress: state.progress,
                    playbackSpeed: state.speed,
                    size: autoDisc,
                    style: widget.vinylStyle,
                    showTonearm: widget.showTonearm && innerW >= 180,
                    isDarkBackdrop: isDarkPlinth,
                    accentColor: accent,
                    centerArtwork: widget.leading,
                    labelTitle: widget.title,
                    labelSubtitle:
                        '${state.speed == 1.0 ? '33⅓' : '${state.speed}×'} RPM',
                    onTap: () => unawaited(controller.togglePlayPause()),
                  ),
                ),
              ),
              SizedBox(height: isTight ? 10 : 14),
              if (widget.title != null ||
                  widget.subtitle != null ||
                  widget.showSpeedButton) ...[
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          if (widget.title != null)
                            Text(
                              widget.title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isTight ? 14 : 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                                color: titleColor,
                              ),
                            ),
                          if (widget.subtitle != null)
                            Text(
                              widget.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isTight ? 11.5 : 12.5,
                                fontWeight: FontWeight.w500,
                                color: subtitleColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (widget.showSpeedButton) ...[
                      const SizedBox(width: 8),
                      WaveSpeedButton(
                        speed: state.speed,
                        speeds: widget.speedOptions,
                        compact: isTight,
                        backgroundColor: isDarkPlinth
                            ? Colors.white.withValues(alpha: 0.12)
                            : deckTheme.textColor.withValues(alpha: 0.06),
                        foregroundColor: titleColor,
                        onSpeedChanged: (s) => controller.setSpeed(s).ignore(),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: isTight ? 8 : 12),
              ],
              _buildWaveformArea(
                deckTheme,
                controller,
                state,
                heightOverride: isTight
                    ? math.min(widget.waveformHeight, 32.0)
                    : widget.waveformHeight,
              ),
              if (widget.showDuration) ...[
                const SizedBox(height: 6),
                _buildDualTimestampRow(
                  state: state,
                  textColor: subtitleColor,
                ),
              ],
              if (widget.showPlayButton ||
                  showSkips ||
                  widget.showLoopButton) ...[
                SizedBox(height: isTight ? 6 : 10),
                _buildTransportRow(
                  controller: controller,
                  state: state,
                  iconColor: titleColor,
                  accent: accent,
                  showSkips: showSkips && innerW >= 195,
                  showSpeedInTransport: false,
                  isDarkSurface: isDarkPlinth,
                  availableWidth: innerW,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// 5b. Responsive 1:1 Square Collector Vinyl Tile (Adapts cleanly from 140dp
  /// grid tiles to 380dp square widgets with zero overflow!).
  Widget _buildResponsiveVinylSquare({
    required Widget Function(
            {required Widget child, EdgeInsetsGeometry? padding})
        wrapPlinth,
    required WavePlayerTheme deckTheme,
    required WaveformPlayerController controller,
    required WavePlayerState state,
    required Color accent,
    required Color titleColor,
    required Color subtitleColor,
    required bool isDarkPlinth,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final hasW =
            constraints.hasBoundedWidth && constraints.maxWidth.isFinite;
        final hasH =
            constraints.hasBoundedHeight && constraints.maxHeight.isFinite;

        Widget buildSquareBody(double w, double h) {
          final tile = math.min(w, h);
          final pad = (tile * 0.065).clamp(8.0, 18.0);
          final isCompactTile = tile < 215;
          final isLargeTile = tile >= 280;
          final showArm = widget.showTonearm && tile >= 210;
          final playSize = (tile * 0.175).clamp(30.0, 46.0);
          final waveH = (tile * 0.115).clamp(18.0, 30.0);
          final titleSize = (tile * 0.068).clamp(11.5, 16.0);
          final subSize = (tile * 0.052).clamp(10.0, 12.5);

          return wrapPlinth(
            padding: EdgeInsets.all(pad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top speed badge row only on spacious square cards.
                if (isLargeTile && widget.showSpeedButton)
                  Align(
                    alignment: Alignment.centerRight,
                    child: WaveSpeedButton(
                      speed: state.speed,
                      speeds: widget.speedOptions,
                      compact: true,
                      backgroundColor: isDarkPlinth
                          ? Colors.white.withValues(alpha: 0.12)
                          : deckTheme.textColor.withValues(alpha: 0.06),
                      foregroundColor: titleColor,
                      onSpeedChanged: (s) => controller.setSpeed(s).ignore(),
                    ),
                  ),
                // Hero spinning vinyl auto-filling upper square canvas!
                Expanded(
                  child: Center(
                    child: _live(
                      (state) => WaveVinylDisc(
                        isPlaying: state.isPlaying,
                        progress: state.progress,
                        playbackSpeed: state.speed,
                        size: widget.vinylSize,
                        style: widget.vinylStyle,
                        showTonearm: showArm,
                        isDarkBackdrop: isDarkPlinth,
                        accentColor: accent,
                        centerArtwork: widget.leading,
                        labelTitle: widget.title,
                        labelSubtitle:
                            '${state.speed == 1.0 ? '33⅓' : '${state.speed}×'} RPM',
                        onTap: () => unawaited(controller.togglePlayPause()),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: isCompactTile ? 6 : 10),
                // Bottom frosted glass HUD bar: title + live waveform + play button.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  spacing: isCompactTile ? 8 : 11,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.title != null)
                            Text(
                              widget.title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: titleSize,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.25,
                                color: titleColor,
                              ),
                            ),
                          if (!isCompactTile && widget.subtitle != null)
                            Text(
                              widget.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: subSize,
                                fontWeight: FontWeight.w500,
                                color: subtitleColor,
                              ),
                            ),
                          SizedBox(height: isCompactTile ? 4 : 6),
                          _buildWaveformArea(
                            deckTheme,
                            controller,
                            state,
                            heightOverride: waveH,
                          ),
                        ],
                      ),
                    ),
                    if (widget.showPlayButton)
                      _buildPlayButton(
                        controller,
                        state,
                        sizeOverride: playSize,
                      ),
                  ],
                ),
              ],
            ),
          );
        }

        if (hasW && hasH) {
          return SizedBox(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: buildSquareBody(constraints.maxWidth, constraints.maxHeight),
          );
        }
        final side = hasW
            ? constraints.maxWidth
            : (hasH ? constraints.maxHeight : 240.0);
        return AspectRatio(
          aspectRatio: 1.0,
          child: buildSquareBody(side, side),
        );
      },
    );
  }

  /// 5c. Responsive Wide Rectangular Vinyl Sleeve & Deck Banner.
  Widget _buildResponsiveVinylHorizontal({
    required Widget Function(
            {required Widget child, EdgeInsetsGeometry? padding})
        wrapPlinth,
    required WavePlayerTheme deckTheme,
    required WaveformPlayerController controller,
    required WavePlayerState state,
    required Color accent,
    required Color titleColor,
    required Color subtitleColor,
    required bool isDarkPlinth,
  }) {
    final showSkips = widget.showSkipButtons ?? true;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.hasBoundedWidth ? constraints.maxWidth : 340.0;
        final isCompact = maxW < 310;
        final pad = isCompact ? 11.0 : 15.0;
        final innerW = math.max(160.0, maxW - pad * 2);
        final showArm = widget.showTonearm && innerW >= 340;
        final rawDisc = (innerW * (showArm ? 0.27 : 0.30)).clamp(68.0, 134.0);
        var discSize = widget.vinylSize != null
            ? math.min(widget.vinylSize!, rawDisc)
            : rawDisc;
        if (constraints.hasBoundedHeight && constraints.maxHeight.isFinite) {
          discSize = math.min(
            discSize,
            math.max(54.0, constraints.maxHeight - pad * 2 - 12.0),
          );
        }

        final playSize = isCompact ? 34.0 : 40.0;
        final waveH = isCompact ? 24.0 : 32.0;

        return wrapPlinth(
          padding: EdgeInsets.all(pad),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: isCompact ? 10 : 14,
            children: [
              // Left: Spinning collector vinyl platter (auto-sized proportionally).
              _live(
                (state) => WaveVinylDisc(
                  isPlaying: state.isPlaying,
                  progress: state.progress,
                  playbackSpeed: state.speed,
                  size: discSize,
                  style: widget.vinylStyle,
                  showTonearm: showArm,
                  isDarkBackdrop: isDarkPlinth,
                  accentColor: accent,
                  centerArtwork: widget.leading,
                  labelTitle: widget.title,
                  labelSubtitle:
                      '${state.speed == 1.0 ? '33⅓' : '${state.speed}×'} RPM',
                  onTap: () => unawaited(controller.togglePlayPause()),
                ),
              ),
              // Right: Flexible metadata, live waveform, timestamps & controls.
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 1,
                            children: [
                              if (widget.title != null)
                                Text(
                                  widget.title!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: isCompact ? 13.5 : 15,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.25,
                                    color: titleColor,
                                  ),
                                ),
                              if (widget.subtitle != null)
                                Text(
                                  widget.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: isCompact ? 11 : 12,
                                    fontWeight: FontWeight.w500,
                                    color: subtitleColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (widget.showSpeedButton && !isCompact) ...[
                          const SizedBox(width: 6),
                          WaveSpeedButton(
                            speed: state.speed,
                            speeds: widget.speedOptions,
                            compact: true,
                            backgroundColor: isDarkPlinth
                                ? Colors.white.withValues(alpha: 0.12)
                                : deckTheme.textColor.withValues(alpha: 0.06),
                            foregroundColor: titleColor,
                            onSpeedChanged: (s) =>
                                controller.setSpeed(s).ignore(),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: isCompact ? 6 : 8),
                    _buildWaveformArea(
                      deckTheme,
                      controller,
                      state,
                      heightOverride: waveH,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (widget.showDuration)
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: _live(
                                (state) => WaveDurationText(
                                  position: state.position,
                                  duration: state.duration,
                                  mode: isCompact
                                      ? WaveDurationDisplayMode.elapsed
                                      : WaveDurationDisplayMode.elapsedAndTotal,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: subtitleColor,
                                  ),
                                  isLoading: state.isLoading,
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showSkips && innerW >= 320)
                              IconButton(
                                tooltip:
                                    'Back ${widget.skipDuration.inSeconds}s',
                                onPressed: state.isReady
                                    ? () => controller
                                        .seekBy(-widget.skipDuration)
                                        .ignore()
                                    : null,
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 30,
                                  minHeight: 30,
                                ),
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  _skipIcon(forward: false),
                                  size: 20,
                                  color: titleColor.withValues(alpha: 0.85),
                                ),
                              ),
                            if (widget.showPlayButton)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                child: _buildPlayButton(
                                  controller,
                                  state,
                                  sizeOverride: playSize,
                                ),
                              ),
                            if (showSkips && innerW >= 320)
                              IconButton(
                                tooltip:
                                    'Forward ${widget.skipDuration.inSeconds}s',
                                onPressed: state.isReady
                                    ? () => controller
                                        .seekBy(widget.skipDuration)
                                        .ignore()
                                    : null,
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 30,
                                  minHeight: 30,
                                ),
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  _skipIcon(forward: true),
                                  size: 20,
                                  color: titleColor.withValues(alpha: 0.85),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 5d. Slim Rectangular Floating Mini Vinyl Player Bar.
  Widget _buildResponsiveVinylMiniBar({
    required Widget Function(
            {required Widget child, EdgeInsetsGeometry? padding})
        wrapPlinth,
    required WavePlayerTheme deckTheme,
    required WaveformPlayerController controller,
    required WavePlayerState state,
    required Color accent,
    required Color titleColor,
    required Color subtitleColor,
    required bool isDarkPlinth,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.hasBoundedWidth ? constraints.maxWidth : 340.0;
        final isTight = maxW < 260;
        final discSize = (maxW * 0.135).clamp(40.0, 50.0);
        final playSize = isTight ? 34.0 : 38.0;

        return wrapPlinth(
          padding: EdgeInsets.symmetric(
            horizontal: isTight ? 9 : 12,
            vertical: isTight ? 7 : 8,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: isTight ? 8 : 11,
            children: [
              _live(
                (state) => WaveVinylDisc(
                  isPlaying: state.isPlaying,
                  progress: state.progress,
                  playbackSpeed: state.speed,
                  size: widget.vinylSize != null
                      ? math.min(widget.vinylSize!, discSize)
                      : discSize,
                  style: widget.vinylStyle,
                  showTonearm: false,
                  isDarkBackdrop: isDarkPlinth,
                  accentColor: accent,
                  centerArtwork: widget.leading,
                  onTap: () => unawaited(controller.togglePlayPause()),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    if (widget.title != null)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isTight ? 12 : 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: titleColor,
                              ),
                            ),
                          ),
                          if (widget.showDuration && maxW >= 245) ...[
                            const SizedBox(width: 6),
                            _live(
                              (state) => WaveDurationText(
                                position: state.position,
                                duration: state.duration,
                                mode: widget.durationDisplayMode,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: subtitleColor,
                                ),
                                isLoading: state.isLoading,
                              ),
                            ),
                          ],
                        ],
                      ),
                    _buildWaveformArea(
                      deckTheme,
                      controller,
                      state,
                      heightOverride: isTight ? 18 : 22,
                    ),
                  ],
                ),
              ),
              if (widget.showSpeedButton && maxW >= 290)
                WaveSpeedButton(
                  speed: state.speed,
                  speeds: widget.speedOptions,
                  compact: true,
                  backgroundColor: isDarkPlinth
                      ? Colors.white.withValues(alpha: 0.12)
                      : deckTheme.textColor.withValues(alpha: 0.06),
                  foregroundColor: titleColor,
                  onSpeedChanged: (s) => controller.setSpeed(s).ignore(),
                ),
              if (widget.showPlayButton)
                _buildPlayButton(
                  controller,
                  state,
                  sizeOverride: playSize,
                ),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Shared Building Blocks
  // ---------------------------------------------------------------------------

  Widget _buildHeaderRow({
    required WavePlayerTheme theme,
    required Color accent,
    required Color titleColor,
    required Color subtitleColor,
    required WaveformPlayerController controller,
    required WavePlayerState state,
    bool isDarkSurface = false,
  }) {
    final badge = widget.leading ??
        _LiquidGlassArtwork(
          accent: accent,
          isPlaying: state.isPlaying,
        );

    return Row(
      spacing: 13,
      children: [
        badge,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              if (widget.title != null)
                Text(
                  widget.title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: titleColor,
                  ),
                ),
              if (widget.subtitle != null)
                Text(
                  widget.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: subtitleColor,
                  ),
                ),
            ],
          ),
        ),
        if (widget.showSpeedButton)
          WaveSpeedButton(
            speed: state.speed,
            speeds: widget.speedOptions,
            backgroundColor: isDarkSurface
                ? Colors.white.withValues(alpha: 0.12)
                : theme.textColor.withValues(alpha: 0.06),
            foregroundColor: isDarkSurface ? Colors.white : theme.textColor,
            onSpeedChanged: (s) => controller.setSpeed(s).ignore(),
          ),
      ],
    );
  }

  Widget _buildDualTimestampRow({
    required WavePlayerState state,
    required Color textColor,
  }) {
    final style = widget.durationTextStyle ??
        TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.15,
          color: textColor,
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: _live(
              (state) => Text(
                (state.isLoading && state.duration == Duration.zero)
                    ? '--:--'
                    : WaveDurationText.format(
                        state.position,
                        forceHours: state.duration.inHours > 0,
                      ),
                maxLines: 1,
                softWrap: false,
                style: style.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: _live(
              (state) => WaveDurationText(
                position: state.position,
                duration: state.duration,
                mode: widget.durationDisplayMode ==
                        WaveDurationDisplayMode.remaining
                    ? WaveDurationDisplayMode.remaining
                    : WaveDurationDisplayMode.total,
                style: style,
                isLoading: state.isLoading,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTransportRow({
    required WaveformPlayerController controller,
    required WavePlayerState state,
    required Color iconColor,
    required Color accent,
    required bool showSkips,
    required bool showSpeedInTransport,
    bool isDarkSurface = false,
    double? availableWidth,
  }) {
    final isTight = availableWidth != null && availableWidth < 235;
    final playSize = isTight
        ? 42.0
        : (widget.playButtonSize < 46 ? 48.0 : widget.playButtonSize);
    final isLooping = state.loopMode == WaveLoopMode.one;
    final isMuted = state.volume <= 0.01;

    Widget buildCleanIcon({
      required IconData icon,
      required String tooltip,
      required VoidCallback? onTap,
      double size = 20,
      Color? color,
    }) {
      return IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
        splashRadius: 20,
        icon: Icon(
          icon,
          size: size,
          color: color ?? iconColor.withValues(alpha: 0.90),
        ),
      );
    }

    return Row(
      children: [
        if (!isTight)
          SizedBox(
            width: 40,
            child: widget.showLoopButton
                ? buildCleanIcon(
                    icon: Icons.repeat_one_rounded,
                    tooltip: isLooping ? 'Disable loop' : 'Loop track',
                    size: 20,
                    color:
                        isLooping ? accent : iconColor.withValues(alpha: 0.56),
                    onTap: () => controller
                        .setLoopMode(
                          isLooping ? WaveLoopMode.off : WaveLoopMode.one,
                        )
                        .ignore(),
                  )
                : const SizedBox.shrink(),
          ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: isTight ? 10 : 16,
            children: [
              if (showSkips)
                buildCleanIcon(
                  icon: _skipIcon(forward: false),
                  tooltip: 'Back ${widget.skipDuration.inSeconds}s',
                  size: isTight ? 21 : 24,
                  onTap: state.isReady
                      ? () => controller.seekBy(-widget.skipDuration).ignore()
                      : null,
                ),
              if (widget.showPlayButton)
                _buildPlayButton(controller, state, sizeOverride: playSize),
              if (showSkips)
                buildCleanIcon(
                  icon: _skipIcon(forward: true),
                  tooltip: 'Forward ${widget.skipDuration.inSeconds}s',
                  size: isTight ? 21 : 24,
                  onTap: state.isReady
                      ? () => controller.seekBy(widget.skipDuration).ignore()
                      : null,
                ),
            ],
          ),
        ),
        if (!isTight)
          SizedBox(
            width: 40,
            child: Align(
              alignment: Alignment.centerRight,
              child: showSpeedInTransport
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: WaveSpeedButton(
                        speed: state.speed,
                        speeds: widget.speedOptions,
                        compact: true,
                        backgroundColor: isDarkSurface
                            ? Colors.white.withValues(alpha: 0.12)
                            : null,
                        foregroundColor: isDarkSurface ? Colors.white : null,
                        onSpeedChanged: (s) => controller.setSpeed(s).ignore(),
                      ),
                    )
                  : buildCleanIcon(
                      icon: isMuted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      tooltip: isMuted ? 'Unmute' : 'Mute',
                      size: 20,
                      color:
                          isMuted ? accent : iconColor.withValues(alpha: 0.56),
                      onTap: () {
                        if (!isMuted) _volumeBeforeMute = state.volume;
                        controller
                            .setVolume(isMuted ? _volumeBeforeMute : 0.0)
                            .ignore();
                      },
                    ),
            ),
          ),
      ],
    );
  }

  Widget _buildPlayButton(
    WaveformPlayerController controller,
    WavePlayerState state, {
    double? sizeOverride,
  }) {
    return WavePlayButton(
      isPlaying: state.isPlaying || state.isBuffering,
      isLoading: state.isLoading || state.isBuffering,
      hasError: state.hasError,
      onPressed: () => unawaited(controller.togglePlayPause()),
      onRetry: () => unawaited(controller.retry()),
      size: sizeOverride ?? widget.playButtonSize,
      backgroundColor: widget.playButtonColor,
      iconColor: widget.playButtonIconColor,
      playIcon: widget.playIcon,
      pauseIcon: widget.pauseIcon,
      animatedIcon: widget.animatedIcon,
      iconSize: widget.iconSize,
      animationDuration: widget.animationDuration,
      showGlow: widget.showGlow,
      glowColor: widget.glowColor,
      glowDuration: widget.glowDuration,
      glowRadiusFactor: widget.glowRadiusFactor,
      glowCount: widget.glowCount,
    );
  }

  Widget _buildWaveformArea(
    WavePlayerTheme theme,
    WaveformPlayerController controller,
    WavePlayerState state, {
    double? heightOverride,
  }) {
    final effectiveHeight = heightOverride ?? widget.waveformHeight;

    if (state.hasError) {
      return _buildErrorBanner(
        theme,
        controller,
        state.errorMessage,
        height: effectiveHeight,
      );
    }

    if (state.waveform.isEmpty) {
      return _WaveformLoadingSkeleton(
        height: effectiveHeight,
        baseColor: widget.inactiveColor ?? theme.inactiveWaveformColor,
        accentColor: widget.activeColor ?? theme.activeWaveformColor,
        barWidth: widget.barWidth,
        barSpacing: widget.barSpacing,
        barRadius: widget.barRadius,
        minBarHeight: widget.minBarHeight,
      );
    }

    return AnimatedBuilder(
      animation: Listenable.merge([_entranceAnimation, controller]),
      builder: (context, _) {
        final state = controller.state;
        return WaveformSlider(
          value: state.position.inMilliseconds.toDouble(),
          max: state.duration.inMilliseconds.toDouble(),
          bufferedValue: state.bufferedPosition.inMilliseconds.toDouble(),
          isPlaying: state.isPlaying,
          playbackSpeed: state.speed,
          enableLiveBreathing: widget.enableLiveBreathing,
          samples: state.waveform,
          onChangeStart: () {
            _isScrubbing = true;
            controller.beginScrub();
          },
          onChanged: (ms) {
            if (!_isScrubbing) return;
            controller.updateScrub(Duration(milliseconds: ms.round()));
          },
          onChangeEnd: (ms) {
            if (!_isScrubbing) return;
            _isScrubbing = false;
            controller.endScrub(Duration(milliseconds: ms.round())).ignore();
          },
          onTogglePlayPause: () => unawaited(controller.togglePlayPause()),
          activeColor: widget.activeColor,
          activeGradientColors: widget.activeGradientColors,
          inactiveColor: widget.inactiveColor,
          bufferedColor: widget.bufferedColor,
          thumbColor: widget.thumbColor,
          height: effectiveHeight,
          thumbSize: widget.thumbSize,
          thumbShape: widget.thumbShape,
          waveformStyle: widget.waveformStyle,
          resampleMode: widget.resampleMode,
          barWidth: widget.barWidth,
          barSpacing: widget.barSpacing,
          barRadius: widget.barRadius,
          minBarHeight: widget.minBarHeight,
          animationProgress: _entranceAnimation.value,
          enableHaptics: widget.enableHaptics,
          showTooltip: widget.showTooltip,
        );
      },
    );
  }

  Widget _buildErrorBanner(
    WavePlayerTheme theme,
    WaveformPlayerController controller,
    String? errorMessage, {
    double? height,
  }) {
    final effectiveHeight = math.max(30.0, height ?? widget.waveformHeight);
    return Container(
      height: effectiveHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: theme.errorColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.errorColor.withValues(alpha: 0.24),
          width: 0.9,
        ),
      ),
      child: Row(
        spacing: 8,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 16,
            color: theme.errorColor,
          ),
          Expanded(
            child: Text(
              errorMessage ?? 'Unable to load audio',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: theme.errorColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          InkWell(
            onTap: () => unawaited(controller.retry()),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: theme.errorColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Retry',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: theme.errorColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Artistic Apple Music–inspired mesh-gradient album artwork squircle with a
/// subtle glass specular highlight and live soundwave bars while playing.
class _LiquidGlassArtwork extends StatefulWidget {
  const _LiquidGlassArtwork({
    required this.accent,
    required this.isPlaying,
  });

  final Color accent;
  final bool isPlaying;

  @override
  State<_LiquidGlassArtwork> createState() => _LiquidGlassArtworkState();
}

class _LiquidGlassArtworkState extends State<_LiquidGlassArtwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _LiquidGlassArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  bool _reduceMotion = false;
  bool _isMoving = false;

  void _syncAnimation() {
    final shouldMove = widget.isPlaying && !_reduceMotion;
    if (shouldMove == _isMoving) return;
    _isMoving = shouldMove;
    if (shouldMove) {
      unawaited(_controller.repeat());
    } else {
      _controller.stop();
      unawaited(
        _controller.animateTo(
          0.0,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hsl = HSLColor.fromColor(widget.accent);
    final warm = hsl
        .withHue((hsl.hue - 24) % 360)
        .withLightness((hsl.lightness + 0.12).clamp(0.35, 0.80))
        .toColor();
    final cool = hsl
        .withHue((hsl.hue + 42) % 360)
        .withLightness((hsl.lightness - 0.06).clamp(0.22, 0.68))
        .toColor();

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: widget.accent.withValues(alpha: 0.28),
            blurRadius: 14,
            spreadRadius: -3,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [warm, widget.accent, cool],
                  ),
                ),
              ),
            ),
            // Soft artistic glass crescent highlight.
            Positioned(
              top: -12,
              left: -10,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.42),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Delicate inner specular rim.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.30),
                    width: 0.9,
                  ),
                ),
              ),
            ),
            Center(
              child: CustomPaint(
                size: const Size(20, 18),
                painter: _MiniEqPainter(
                  animation: _controller,
                  isPlaying: widget.isPlaying,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zero-rebuild 120fps mini equalizer bars inside [_LiquidGlassArtwork].
class _MiniEqPainter extends CustomPainter {
  _MiniEqPainter({
    required this.animation,
    required this.isPlaying,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final bool isPlaying;

  static const _idle = [7.0, 15.0, 11.0, 6.0];
  static const _phases = [0.0, 1.5, 3.0, 4.4];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..isAntiAlias = true
      ..color = Colors.white.withValues(alpha: 0.94);

    const barW = 2.6;
    const gap = 2.6;
    const totalW = barW * 4 + gap * 3;
    final startX = (size.width - totalW) / 2;
    final t = animation.value * math.pi * 2;
    const cap = Radius.circular(barW / 2);

    for (var i = 0; i < 4; i++) {
      final h = isPlaying
          ? (5.0 + 12.0 * (0.5 + 0.5 * math.sin(t + _phases[i])))
          : _idle[i];
      final x = startX + i * (barW + gap);
      final top = (size.height - h) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, top, barW, h), cap),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniEqPainter oldDelegate) =>
      oldDelegate.isPlaying != isPlaying || oldDelegate.animation != animation;
}

/// Seamless, zero-rebuild Liquid Glass waveform shimmer placeholder displayed
/// while real waveform peaks are being extracted.
class _WaveformLoadingSkeleton extends StatefulWidget {
  const _WaveformLoadingSkeleton({
    required this.height,
    required this.baseColor,
    required this.accentColor,
    required this.barWidth,
    required this.barSpacing,
    required this.barRadius,
    required this.minBarHeight,
  });

  final double height;
  final Color baseColor;
  final Color accentColor;
  final double barWidth;
  final double barSpacing;
  final double barRadius;
  final double minBarHeight;

  @override
  State<_WaveformLoadingSkeleton> createState() =>
      _WaveformLoadingSkeletonState();
}

class _WaveformLoadingSkeletonState extends State<_WaveformLoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      unawaited(_controller.repeat());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: CustomPaint(
        painter: _WaveformSkeletonPainter(
          animation: _controller,
          baseColor: widget.baseColor,
          accentColor: widget.accentColor,
          barWidth: widget.barWidth,
          barSpacing: widget.barSpacing,
          barRadius: widget.barRadius,
          minBarHeight: widget.minBarHeight,
          devicePixelRatio: dpr,
        ),
      ),
    );
  }
}

class _WaveformSkeletonPainter extends CustomPainter {
  _WaveformSkeletonPainter({
    required this.animation,
    required this.baseColor,
    required this.accentColor,
    required this.barWidth,
    required this.barSpacing,
    required this.barRadius,
    required this.minBarHeight,
    required this.devicePixelRatio,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color baseColor;
  final Color accentColor;
  final double barWidth;
  final double barSpacing;
  final double barRadius;
  final double minBarHeight;
  final double devicePixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final dpr = devicePixelRatio > 0 ? devicePixelRatio : 1.0;
    final tx = canvas.getTransform()[12];
    final ty = canvas.getTransform()[13];

    double snapX(double x) => ((x + tx) * dpr).roundToDouble() / dpr - tx;
    double snapY(double y) => ((y + ty) * dpr).roundToDouble() / dpr - ty;

    final barW = math.max(1.0, (barWidth * dpr).roundToDouble()) / dpr;
    final spacing = math.max(1.0, (barSpacing * dpr).roundToDouble()) / dpr;
    final pitch = barW + spacing;
    final count = math.max(1, ((size.width + spacing) / pitch).floor());
    final totalW = count * barW + (count - 1) * spacing;
    final startX = snapX((size.width - totalW) * 0.5);
    final midY = size.height * 0.5;
    final maxH = size.height * 0.72;
    final minH = math.min(minBarHeight, maxH);
    final radius = Radius.circular(math.min(barRadius, barW * 0.5));

    // Smooth periodic shimmer sweep + gentle harmonic breathing (exact 2π period).
    final progress = animation.value;
    final sweepCenter = -0.25 + progress * 1.5;
    final breathAngle = progress * math.pi * 2.0;

    final paint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    for (var i = 0; i < count; i++) {
      final t = count > 1 ? i / (count - 1) : 0.5;
      // Sculpted musical-phrase silhouette so loading feels native & alive.
      final edgeTaper = math.sin(t * math.pi).clamp(0.0, 1.0);
      final phrase = 0.34 +
          0.30 * math.sin(t * math.pi * 3.0 + 0.4).abs() +
          0.22 * math.sin(t * math.pi * 7.0 + 1.1).abs();
      final breath = 0.88 + 0.12 * math.sin(breathAngle - t * math.pi * 4.0);
      final amp = (phrase * (0.22 + 0.78 * edgeTaper) * breath).clamp(0.0, 1.0);

      final barH = (minH + (maxH - minH) * amp).clamp(minH, size.height);
      final top = snapY(midY - barH * 0.5);
      final bottom = snapY(midY + barH * 0.5);
      final left = snapX(startX + i * pitch);

      // Soft traveling luminous accent sheen across the silhouette.
      final dist = (t - sweepCenter) / 0.18;
      final glow = math.exp(-0.5 * dist * dist);
      final base = baseColor.withValues(
        alpha: (baseColor.a * (0.48 + 0.28 * glow)).clamp(0.0, 1.0),
      );
      paint.color = Color.lerp(base, accentColor, glow * 0.42) ?? base;

      canvas.drawRRect(
        RRect.fromLTRBR(left, top, left + barW, bottom, radius),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformSkeletonPainter oldDelegate) =>
      oldDelegate.baseColor != baseColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.barWidth != barWidth ||
      oldDelegate.barSpacing != barSpacing ||
      oldDelegate.barRadius != barRadius ||
      oldDelegate.minBarHeight != minBarHeight ||
      oldDelegate.devicePixelRatio != devicePixelRatio;
}
