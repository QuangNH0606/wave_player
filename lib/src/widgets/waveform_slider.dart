// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/wave_player_theme.dart';
import '../waveform/waveform_resampler.dart';
import 'analytical_aa.dart';
import 'wave_duration_text.dart';
import 'waveform_painter.dart';

/// Interactive audio waveform slider supporting 120fps liquid playhead
/// interpolation, subtle organic breathing while playing, tap-to-seek,
/// horizontal scrubbing, buffered progress, smooth tooltips, keyboard
/// navigation, RTL, and full screen-reader accessibility.
///
/// Works standalone with any audio backend or integrated inside `WaveformPlayer`.
class WaveformSlider extends StatefulWidget {
  /// Creates a [WaveformSlider].
  const WaveformSlider({
    super.key,
    required this.value,
    required this.max,
    required this.samples,
    this.bufferedValue = 0.0,
    this.isPlaying = false,
    this.playbackSpeed = 1.0,
    this.enableLiveBreathing = true,
    this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.onTogglePlayPause,
    this.activeColor,
    this.activeGradientColors,
    this.inactiveColor,
    this.bufferedColor,
    this.thumbColor,
    this.thumbCenterColor,
    this.height = 36.0,
    this.thumbSize = 14.0,
    this.thumbShape = ThumbShape.verticalBar,
    this.waveformStyle = WaveformStyle.bars,
    this.resampleMode = WaveformResampleMode.peak,
    this.barWidth = 2.4,
    this.barSpacing = 2.2,
    this.barRadius = 2.0,
    this.minBarHeight = 3.0,
    this.animationProgress = 1.0,
    this.enableHaptics = true,
    this.showTooltip = true,
    this.tooltipFormatter,
    this.keyboardStepFraction = 0.05,
    this.semanticLabel = 'Audio timeline',
    this.focusNode,
  });

  /// Current playback value (for example, milliseconds).
  final double value;

  /// Maximum track value (for example, total duration in milliseconds).
  final double max;

  /// Buffered position value in the same units as [value] and [max].
  final double bufferedValue;

  /// Whether audio is actively playing. Enables 60–120fps liquid playhead
  /// interpolation between engine position ticks and gentle organic wave
  /// breathing.
  final bool isPlaying;

  /// Active playback speed multiplier used for smooth playhead interpolation.
  final double playbackSpeed;

  /// Whether to animate subtle organic wave breathing while [isPlaying] is `true`.
  final bool enableLiveBreathing;

  /// Normalized amplitude samples (`0.0..1.0`). Automatically resampled to fit
  /// the available horizontal width without re-fetching audio.
  final List<double> samples;

  /// Called continuously while the user scrubs or taps to seek.
  final ValueChanged<double>? onChanged;

  /// Called when an interactive seek gesture begins.
  final VoidCallback? onChangeStart;

  /// Called when an interactive seek gesture finishes or is cancelled, passing
  /// the final committed value.
  ///
  /// Also called shortly after the slider was removed in the middle of a drag,
  /// so check `mounted` before calling `setState`.
  final ValueChanged<double>? onChangeEnd;

  /// Optional callback invoked when the user presses `Space` while focused.
  final VoidCallback? onTogglePlayPause;

  /// Override color for the played portion of the waveform.
  final Color? activeColor;

  /// Optional multi-stop horizontal gradient colors applied to the played
  /// portion of any [WaveformStyle].
  final List<Color>? activeGradientColors;

  /// Override color for the unplayed portion of the waveform.
  final Color? inactiveColor;

  /// Override color for the buffered portion of the waveform.
  final Color? bufferedColor;

  /// Override color for the slider thumb.
  final Color? thumbColor;

  /// Override color for the thumb center dot or outer contrast ring.
  final Color? thumbCenterColor;

  /// Vertical height of the waveform area.
  final double height;

  /// Base size of the thumb (used primarily for [ThumbShape.circle]).
  final double thumbSize;

  /// Shape of the draggable thumb.
  final ThumbShape thumbShape;

  /// Visual rendering style of the waveform.
  final WaveformStyle waveformStyle;

  /// Downsampling aggregation mode when fitting samples to the viewport width.
  final WaveformResampleMode resampleMode;

  /// Width of each bar in logical pixels.
  final double barWidth;

  /// Horizontal spacing between bars in logical pixels.
  final double barSpacing;

  /// Corner radius of each bar.
  final double barRadius;

  /// Minimum height of each bar in logical pixels.
  final double minBarHeight;

  /// Entrance animation progress (`0.0..1.0`).
  final double animationProgress;

  /// Whether to emit subtle haptic feedback on grab/seek interactions.
  final bool enableHaptics;

  /// Whether to display a floating timestamp badge while dragging or hovering.
  final bool showTooltip;

  /// Optional formatter for the tooltip text given a value in `[0, max]`.
  final String Function(double value)? tooltipFormatter;

  /// Fraction of [max] stepped by `ArrowLeft` / `ArrowRight` keyboard actions.
  final double keyboardStepFraction;

  /// Accessibility label announced by screen readers.
  final String semanticLabel;

  /// Optional [FocusNode] for keyboard navigation control.
  final FocusNode? focusNode;

  @override
  State<WaveformSlider> createState() => _WaveformSliderState();
}

class _WaveformSliderState extends State<WaveformSlider>
    with TickerProviderStateMixin {
  late final AnimationController _thumbScaleController;
  late final CurvedAnimation _thumbScaleCurve;
  late final Animation<double> _thumbScaleAnimation;

  // Drives 60–120fps liquid playhead interpolation & infinite organic breathing
  // directly on the GPU painter layer (ZERO widget rebuilds per frame!).
  late final Ticker _motionTicker;
  final Stopwatch _clock = Stopwatch();
  Duration _lastTickElapsed = Duration.zero;
  double _anchorValue = 0.0;
  int _anchorTimeUs = 0;
  double _smoothValue = 0.0;
  double _breathPhase = 0.0; // Continuous monotonic seconds (never wraps!).
  double _breathIntensity = 0.0;
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);
  final WaveformLiveMotion _liveMotion = WaveformLiveMotion();
  late final Listenable _repaintListenable;

  bool _isDragging = false;
  bool _reduceMotion = false;
  double _dragValue = 0.0;
  double? _hoverProgress;

  // Memoized resampling state to avoid recomputing on every frame.
  List<double>? _cachedSourceSamples;
  int _cachedBarCount = -1;
  WaveformResampleMode? _cachedResampleMode;
  List<double> _resampledSamples = const [];

  @override
  void initState() {
    super.initState();
    _clock.start();
    _smoothValue = widget.value;
    _anchorValue = widget.value;
    _anchorTimeUs = _clock.elapsedMicroseconds;

    _thumbScaleController = AnimationController(
      duration: const Duration(milliseconds: 200),
      reverseDuration: const Duration(milliseconds: 280),
      vsync: this,
    );
    _thumbScaleCurve = CurvedAnimation(
      parent: _thumbScaleController,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInOutCubic,
    );
    _thumbScaleAnimation = Tween<double>(begin: 1.0, end: 1.28)
        .animate(_thumbScaleCurve)
      ..addListener(_syncLiveMotion);
    _repaintListenable = Listenable.merge([
      _thumbScaleAnimation,
      _paintTick,
      AnalyticalCircleAtlas.readyNotifier,
    ]);

    _motionTicker = createTicker(_onMotionTick);
    _syncLiveMotion();
    _syncTickerState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  bool get _breathes => widget.enableLiveBreathing && !_reduceMotion;

  void _syncLiveMotion() {
    _liveMotion
      ..progress = _progress
      ..thumbScale = _thumbScaleAnimation.value
      ..breathPhase = _breathPhase
      ..breathIntensity = _breathIntensity;
  }

  @override
  void didUpdateWidget(covariant WaveformSlider oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!_isDragging) {
      final valueChanged = widget.value != oldWidget.value;
      final playStateChanged = widget.isPlaying != oldWidget.isPlaying;
      final speedChanged = widget.playbackSpeed != oldWidget.playbackSpeed;

      if (valueChanged || playStateChanged || speedChanged) {
        _anchorValue = widget.value;
        _anchorTimeUs = _clock.elapsedMicroseconds;
      }

      // Snap immediately when paused, reset, or after a large seek jump.
      final delta = (widget.value - _smoothValue).abs();
      if (!widget.isPlaying || delta > 450 || widget.value == 0) {
        _smoothValue = widget.value;
        _anchorValue = widget.value;
        _anchorTimeUs = _clock.elapsedMicroseconds;
      }
    }

    if (widget.isPlaying != oldWidget.isPlaying ||
        widget.enableLiveBreathing != oldWidget.enableLiveBreathing) {
      _syncTickerState();
    }
    _syncLiveMotion();
  }

  void _syncTickerState() {
    final needsMotion =
        widget.isPlaying || (_breathIntensity > 0.005 && _breathes);
    if (needsMotion && !_motionTicker.isActive) {
      _lastTickElapsed = Duration.zero;
      _anchorValue = widget.value;
      _anchorTimeUs = _clock.elapsedMicroseconds;
      _motionTicker.start();
    } else if (!needsMotion && _motionTicker.isActive) {
      _motionTicker.stop();
    }
  }

  void _onMotionTick(Duration elapsed) {
    if (!mounted) return;
    final dtMs = _lastTickElapsed == Duration.zero
        ? 8.33
        : (elapsed - _lastTickElapsed).inMicroseconds / 1000.0;
    _lastTickElapsed = elapsed;
    final safeDtMs = dtMs.clamp(0.0, 50.0);
    final dtSec = safeDtMs / 1000.0;

    // 1. Anchor-based 120fps playhead interpolation (zero 200ms sawtooth pull-back!).
    if (widget.isPlaying && !_isDragging && widget.max > 0) {
      final sinceAnchorMs =
          (_clock.elapsedMicroseconds - _anchorTimeUs) / 1000.0;
      final target = (_anchorValue + sinceAnchorMs * widget.playbackSpeed)
          .clamp(0.0, widget.max);
      final projected = _smoothValue + safeDtMs * widget.playbackSpeed;
      final clockError = target - projected;
      final corrected = clockError.abs() > 450
          ? target
          : projected + clockError * (dtSec * 8.0).clamp(0.0, 1.0);
      _smoothValue = corrected.clamp(0.0, widget.max);
    } else if (!_isDragging) {
      _smoothValue = widget.value;
    }

    // 2. Infinite seamless organic breathing fade-in/out (ZERO modulo wrap!).
    final targetBreath = (widget.isPlaying && _breathes) ? 1.0 : 0.0;
    _breathIntensity +=
        (targetBreath - _breathIntensity) * (dtSec * 6.0).clamp(0.0, 1.0);
    if (_breathIntensity > 0.005) {
      // Accumulate continuous time in seconds — never wraps at 2π, so harmonic
      // wave speeds never experience a periodic phase jump or loop reset!
      _breathPhase += dtSec;
    } else {
      _breathIntensity = 0.0;
      if (!widget.isPlaying) {
        _motionTicker.stop();
      }
    }

    _syncLiveMotion();
    _paintTick.value++;
  }

  @override
  void dispose() {
    final onChangeEnd = widget.onChangeEnd;
    if (_isDragging && onChangeEnd != null) {
      // Whoever handled `onChangeStart` is still waiting for the end. Listeners
      // must not be notified while the tree is being taken down.
      final committed = _dragValue;
      scheduleMicrotask(() => onChangeEnd(committed));
    }
    _clock.stop();
    _motionTicker.dispose();
    _paintTick.dispose();
    _thumbScaleAnimation.removeListener(_syncLiveMotion);
    _thumbScaleCurve.dispose();
    _thumbScaleController.dispose();
    super.dispose();
  }

  bool get _isInteractive =>
      widget.onChanged != null || widget.onChangeEnd != null;

  double get _currentValue => _isDragging ? _dragValue : _smoothValue;

  double get _progress {
    if (widget.max <= 0) return 0.0;
    return (_currentValue / widget.max).clamp(0.0, 1.0);
  }

  double get _bufferedProgress {
    if (widget.max <= 0) return 0.0;
    return (widget.bufferedValue / widget.max).clamp(0.0, 1.0);
  }

  ({double barWidth, double barSpacing}) _effectiveMetrics(double dpr) =>
      WaveformGeometry.effectiveMetrics(
        style: widget.waveformStyle,
        barWidth: widget.barWidth,
        barSpacing: widget.barSpacing,
        devicePixelRatio: dpr,
      );

  int _computeBarCount(double width, double dpr) {
    if (width <= 0) return 0;
    final metrics = _effectiveMetrics(dpr);
    final unit = metrics.barWidth + metrics.barSpacing;
    if (unit <= 0) return 1;
    final raw = ((width + metrics.barSpacing) / unit).floor();
    if (widget.waveformStyle == WaveformStyle.smoothLine ||
        widget.waveformStyle == WaveformStyle.oscilloscope ||
        widget.waveformStyle == WaveformStyle.ribbon ||
        widget.waveformStyle == WaveformStyle.dnaHelix) {
      return raw.clamp(2, 160);
    }
    return math.max(1, raw);
  }

  List<double> _getResampled(int barCount) {
    if (widget.samples.isEmpty || barCount <= 0) return const [];
    if (identical(_cachedSourceSamples, widget.samples) &&
        _cachedBarCount == barCount &&
        _cachedResampleMode == widget.resampleMode) {
      return _resampledSamples;
    }
    _cachedSourceSamples = widget.samples;
    _cachedBarCount = barCount;
    _cachedResampleMode = widget.resampleMode;
    _resampledSamples = WaveformResampler.resample(
      widget.samples,
      barCount,
      mode: widget.resampleMode,
    );
    return _resampledSamples;
  }

  double _valueFromLocalDx(double dx, Size size, bool isRtl, double dpr) {
    final metrics = _effectiveMetrics(dpr);
    final barCount = _computeBarCount(size.width, dpr);
    final geometry = WaveformGeometry.compute(
      size: size,
      barCount: barCount,
      barWidth: metrics.barWidth,
      barSpacing: metrics.barSpacing,
      devicePixelRatio: dpr,
    );
    final p = geometry.dxToProgress(dx, isRtl: isRtl);
    return p * widget.max;
  }

  double _progressFromLocalDx(double dx, Size size, bool isRtl, double dpr) {
    final metrics = _effectiveMetrics(dpr);
    final barCount = _computeBarCount(size.width, dpr);
    final geometry = WaveformGeometry.compute(
      size: size,
      barCount: barCount,
      barWidth: metrics.barWidth,
      barSpacing: metrics.barSpacing,
      devicePixelRatio: dpr,
    );
    return geometry.dxToProgress(dx, isRtl: isRtl);
  }

  void _triggerHaptic(VoidCallback action) {
    if (widget.enableHaptics) {
      action();
    }
  }

  void _handleDragStart(
    DragStartDetails details,
    Size size,
    bool isRtl,
    double dpr,
  ) {
    if (!_isInteractive || widget.max <= 0) return;
    final nextVal =
        _valueFromLocalDx(details.localPosition.dx, size, isRtl, dpr);
    setState(() {
      _isDragging = true;
      _dragValue = nextVal;
      _smoothValue = nextVal;
      _syncLiveMotion();
    });
    widget.onChangeStart?.call();
    widget.onChanged?.call(nextVal);
    _thumbScaleController.forward();
    _triggerHaptic(HapticFeedback.lightImpact);
  }

  void _handleDragUpdate(
    DragUpdateDetails details,
    Size size,
    bool isRtl,
    double dpr,
  ) {
    if (!_isDragging || widget.max <= 0) return;
    final nextVal =
        _valueFromLocalDx(details.localPosition.dx, size, isRtl, dpr);
    setState(() {
      _dragValue = nextVal;
      _smoothValue = nextVal;
      _syncLiveMotion();
    });
    widget.onChanged?.call(nextVal);
  }

  void _finishDrag() {
    if (!_isDragging) return;
    final committed = _dragValue;
    setState(() {
      _isDragging = false;
      _smoothValue = committed;
      _anchorValue = committed;
      _anchorTimeUs = _clock.elapsedMicroseconds;
      _syncLiveMotion();
    });
    _thumbScaleController.reverse();
    widget.onChangeEnd?.call(committed);
    _triggerHaptic(HapticFeedback.selectionClick);
  }

  void _handleTapDown(TapDownDetails details) {
    if (!_isInteractive || widget.max <= 0) return;
    _thumbScaleController.forward();
    _triggerHaptic(HapticFeedback.lightImpact);
  }

  void _handleTapCancel() {
    if (!_isDragging) {
      _thumbScaleController.reverse();
    }
  }

  void _handleTapUp(
    TapUpDetails details,
    Size size,
    bool isRtl,
    double dpr,
  ) {
    if (!_isInteractive || widget.max <= 0) {
      _thumbScaleController.reverse();
      return;
    }
    final nextVal =
        _valueFromLocalDx(details.localPosition.dx, size, isRtl, dpr);
    _smoothValue = nextVal;
    _anchorValue = nextVal;
    _anchorTimeUs = _clock.elapsedMicroseconds;
    _syncLiveMotion();
    _paintTick.value++;
    widget.onChangeStart?.call();
    widget.onChanged?.call(nextVal);
    widget.onChangeEnd?.call(nextVal);
    _thumbScaleController.reverse();
    _triggerHaptic(HapticFeedback.selectionClick);
  }

  void _stepByFraction(double deltaFraction) {
    if (!_isInteractive || widget.max <= 0) return;
    final next =
        (widget.value + widget.max * deltaFraction).clamp(0.0, widget.max);
    _smoothValue = next;
    _anchorValue = next;
    _anchorTimeUs = _clock.elapsedMicroseconds;
    _syncLiveMotion();
    _paintTick.value++;
    widget.onChangeStart?.call();
    widget.onChanged?.call(next);
    widget.onChangeEnd?.call(next);
  }

  void _jumpToFraction(double fraction) {
    if (!_isInteractive || widget.max <= 0) return;
    final next = (widget.max * fraction).clamp(0.0, widget.max);
    _smoothValue = next;
    _anchorValue = next;
    _anchorTimeUs = _clock.elapsedMicroseconds;
    _syncLiveMotion();
    _paintTick.value++;
    widget.onChangeStart?.call();
    widget.onChanged?.call(next);
    widget.onChangeEnd?.call(next);
  }

  String _formatValue(double val) {
    final formatter = widget.tooltipFormatter;
    if (formatter != null) return formatter(val);
    final forceHours = widget.max >= const Duration(hours: 1).inMilliseconds;
    return WaveDurationText.format(
      Duration(milliseconds: val.round()),
      forceHours: forceHours,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = WavePlayerTheme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    final activeColor = widget.activeColor ?? theme.activeWaveformColor;
    final inactiveColor = widget.inactiveColor ?? theme.inactiveWaveformColor;
    final bufferedColor = widget.bufferedColor ?? theme.bufferedWaveformColor;
    final thumbColor = widget.thumbColor ?? theme.thumbColor;
    final thumbCenterColor = widget.thumbCenterColor ?? theme.thumbCenterColor;

    final step = widget.keyboardStepFraction.clamp(0.01, 0.5);
    final currentPct = '${(_progress * 100).round()}%';

    return Semantics(
      slider: true,
      enabled: _isInteractive && widget.max > 0,
      label: widget.semanticLabel,
      value: widget.max > 0
          ? '${_formatValue(_currentValue)} ($currentPct)'
          : '0%',
      increasedValue: widget.max > 0
          ? _formatValue(
              (_currentValue + widget.max * step).clamp(0.0, widget.max),
            )
          : null,
      decreasedValue: widget.max > 0
          ? _formatValue(
              (_currentValue - widget.max * step).clamp(0.0, widget.max),
            )
          : null,
      onIncrease:
          _isInteractive && widget.max > 0 ? () => _stepByFraction(step) : null,
      onDecrease: _isInteractive && widget.max > 0
          ? () => _stepByFraction(-step)
          : null,
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        enabled: _isInteractive,
        shortcuts: <ShortcutActivator, Intent>{
          const SingleActivator(LogicalKeyboardKey.arrowRight):
              _SeekDeltaIntent(isRtl ? -step : step),
          const SingleActivator(LogicalKeyboardKey.arrowLeft):
              _SeekDeltaIntent(isRtl ? step : -step),
          const SingleActivator(LogicalKeyboardKey.home):
              const _SeekJumpIntent(0.0),
          const SingleActivator(LogicalKeyboardKey.end):
              const _SeekJumpIntent(1.0),
          if (widget.onTogglePlayPause != null)
            const SingleActivator(
              LogicalKeyboardKey.space,
              includeRepeats: false,
            ): const _TogglePlayIntent(),
        },
        actions: <Type, Action<Intent>>{
          _SeekDeltaIntent: CallbackAction<_SeekDeltaIntent>(
            onInvoke: (intent) {
              _stepByFraction(intent.deltaFraction);
              return null;
            },
          ),
          _SeekJumpIntent: CallbackAction<_SeekJumpIntent>(
            onInvoke: (intent) {
              _jumpToFraction(intent.fraction);
              return null;
            },
          ),
          _TogglePlayIntent: CallbackAction<_TogglePlayIntent>(
            onInvoke: (_) {
              widget.onTogglePlayPause?.call();
              return null;
            },
          ),
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width =
                constraints.maxWidth.isFinite ? constraints.maxWidth : 200.0;
            final size = Size(width, widget.height);
            final metrics = _effectiveMetrics(dpr);
            final barCount = _computeBarCount(width, dpr);
            final displaySamples = _getResampled(barCount);
            final geometry = WaveformGeometry.compute(
              size: size,
              barCount: displaySamples.length,
              barWidth: metrics.barWidth,
              barSpacing: metrics.barSpacing,
              devicePixelRatio: dpr,
            );

            final activeTooltipProgress =
                _isDragging ? _progress : _hoverProgress;

            return MouseRegion(
              cursor: _isInteractive && widget.max > 0
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onHover: (event) {
                if (!widget.showTooltip || widget.max <= 0) return;
                final p = _progressFromLocalDx(
                  event.localPosition.dx,
                  size,
                  isRtl,
                  dpr,
                );
                if (_hoverProgress != p) {
                  setState(() => _hoverProgress = p);
                }
              },
              onExit: (_) {
                if (_hoverProgress != null) {
                  setState(() => _hoverProgress = null);
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // Screen readers use the slider's increase/decrease actions; a
                // tap or scroll action would seek to an arbitrary position.
                excludeFromSemantics: true,
                onTapDown: _handleTapDown,
                onTapCancel: _handleTapCancel,
                onTapUp: (details) => _handleTapUp(details, size, isRtl, dpr),
                onHorizontalDragStart: (details) =>
                    _handleDragStart(details, size, isRtl, dpr),
                onHorizontalDragUpdate: (details) =>
                    _handleDragUpdate(details, size, isRtl, dpr),
                onHorizontalDragEnd: (_) => _finishDrag(),
                onHorizontalDragCancel: _finishDrag,
                child: SizedBox(
                  width: width,
                  height: widget.height,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          size: size,
                          painter: WaveformPainter(
                            samples: displaySamples,
                            progress: _progress,
                            bufferedProgress: _bufferedProgress,
                            hoverProgress: _isDragging ? null : _hoverProgress,
                            activeColor: activeColor,
                            activeGradientColors: widget.activeGradientColors,
                            inactiveColor: inactiveColor,
                            bufferedColor: bufferedColor,
                            thumbColor: thumbColor,
                            thumbCenterColor: thumbCenterColor,
                            thumbSize: widget.thumbSize,
                            thumbScale: _thumbScaleAnimation.value,
                            thumbShape: widget.thumbShape,
                            waveformStyle: widget.waveformStyle,
                            barWidth: widget.barWidth,
                            barSpacing: widget.barSpacing,
                            barRadius: widget.barRadius,
                            minBarHeight: widget.minBarHeight,
                            animationProgress: widget.animationProgress,
                            isRtl: isRtl,
                            devicePixelRatio: dpr,
                            breathPhase: _breathPhase,
                            breathIntensity: _breathIntensity,
                            liveMotion: _liveMotion,
                            repaint: _repaintListenable,
                          ),
                        ),
                      ),
                      if (widget.showTooltip &&
                          widget.max > 0 &&
                          activeTooltipProgress != null)
                        _buildTooltip(
                          theme: theme,
                          dx: geometry.progressToDx(
                            activeTooltipProgress,
                            isRtl: isRtl,
                          ),
                          label: _formatValue(
                            activeTooltipProgress * widget.max,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTooltip({
    required WavePlayerTheme theme,
    required double dx,
    required String label,
  }) {
    return Positioned(
      left: 0,
      right: 0,
      top: -_tooltipArea - 8,
      height: _tooltipArea,
      child: IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _TooltipLayout(dx),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) {
              return Opacity(
                opacity: t,
                child: Transform.scale(
                  scale: 0.88 + 0.12 * t,
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
              );
            },
            child: Container(
              constraints: const BoxConstraints(minWidth: 54),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: theme.tooltipBackgroundColor,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: theme.tooltipTextColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SeekDeltaIntent extends Intent {
  const _SeekDeltaIntent(this.deltaFraction);

  final double deltaFraction;
}

class _SeekJumpIntent extends Intent {
  const _SeekJumpIntent(this.fraction);

  final double fraction;
}

class _TogglePlayIntent extends Intent {
  const _TogglePlayIntent();
}

/// Space above the waveform reserved for the tooltip, tall enough for text
/// enlarged by the system.
const double _tooltipArea = 48.0;

/// Centers the tooltip on [dx] while keeping it inside the slider's width.
class _TooltipLayout extends SingleChildLayoutDelegate {
  const _TooltipLayout(this.dx);

  final double dx;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
        (dx - childSize.width / 2)
            .clamp(0.0, math.max(0.0, size.width - childSize.width)),
        size.height - childSize.height,
      );

  @override
  bool shouldRelayout(_TooltipLayout oldDelegate) => oldDelegate.dx != dx;
}
