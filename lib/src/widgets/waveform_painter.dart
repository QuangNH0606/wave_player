// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'analytical_aa.dart';

/// Visual rendering styles for `WaveformSlider` and `WaveformPlayer`.
enum WaveformStyle {
  /// Slender centered liquid-glass capsules with luminous gradient & wavefront sheen.
  bars,

  /// SoundCloud / Apple Music asymmetric capsules with silky fading reflection.
  mirrored,

  /// Luminous equalizer capsules rising smoothly from a delicate horizon line.
  bottomAligned,

  /// Layered translucent aurora area curves with specular top highlight stroke
  /// (iOS 26 Liquid Glass / Apple Weather aesthetic).
  smoothLine,

  /// Optical-fiber fine vertical filaments with a delicate center axis
  /// (Apple Voice Memos / Pro Audio aesthetic).
  needle,

  /// Frosted glass micro-LED VU meter columns with luminous top caps and an
  /// ultra-delicate unlit glass matrix behind.
  segmented,

  /// Shimmering liquid pearl dot matrix with analytical SDF circles aligned
  /// to exact physical pixels.
  dotMatrix,

  /// Multi-strand interwoven harmonic silk waves inspired by Apple Siri &
  /// live spatial audio visualizers.
  oscilloscope,

  /// Centered slender capsules infused with a vibrant Apple Music iridescent
  /// spectral gradient.
  gradientWave,

  /// Delicate glass stems capped with razor-sharp circular pearl nodes.
  lollipop,

  /// Symmetric sculpted acoustic envelope with translucent layered fill and
  /// twin specular upper/lower contour ribbons.
  ribbon,

  /// Pro mastering equalizer columns with suspended floating peak-hold caps.
  peakHold,

  /// Braided bi-phase harmonic double helix with vertical acoustic bridge rungs.
  dnaHelix,

  /// Architectural orthogonal staircase contour inspired by modular synths
  /// and precision DAW metering.
  stepped,

  /// Hi-fi bipolar oscillographic impulse trace across a studio reference axis
  /// with glowing transient crest markers.
  pulseLine,

  /// Connected luminous acoustic constellation with dual-layer starlight nodes
  /// and gossamer drop filaments.
  constellation,
}

/// Shape options for the interactive playback thumb on `WaveformSlider`.
enum ThumbShape {
  /// Translucent pearl glass droplet with soft specular highlight and halo.
  circle,

  /// Ultra-slender luminous tapered playhead light beam.
  verticalBar,

  /// Sleek frosted pill playhead.
  roundedBar,

  /// Hides the thumb completely (luminous wavefront edge indicates progress).
  none,
}

/// Shared horizontal layout metrics used by both [WaveformPainter] and
/// `WaveformSlider` gesture hit-testing so pointer coordinates match rendered
/// geometry to the exact sub-pixel across all 16 [WaveformStyle]s.
@immutable
class WaveformGeometry {
  /// Creates a [WaveformGeometry].
  const WaveformGeometry({
    required this.startX,
    required this.totalWidth,
    required this.barCount,
  });

  /// Leftmost x coordinate of the rendered waveform track.
  final double startX;

  /// Total horizontal span from the start of the first element to the end of
  /// the last element.
  final double totalWidth;

  /// Number of discrete horizontal elements that fit inside the width.
  final int barCount;

  /// Returns pixel-aligned `(barWidth, barSpacing)` tailored for [style] and
  /// [devicePixelRatio] so every bar, stem, LED, and dot renders with identical
  /// physical pixel dimensions (eliminating moiré on fractional DPR displays).
  static ({double barWidth, double barSpacing}) effectiveMetrics({
    required WaveformStyle style,
    required double barWidth,
    required double barSpacing,
    double devicePixelRatio = 1.0,
  }) {
    final dpr = devicePixelRatio > 0 ? devicePixelRatio : 1.0;

    double snapWidth(double logical, {int minPx = 2}) {
      final px = math.max(minPx, (logical * dpr).round());
      return px / dpr;
    }

    double snapEvenWidth(double logical, {int minPx = 4}) {
      var px = math.max(minPx, (logical * dpr).round());
      if (px.isOdd) px += 1;
      return px / dpr;
    }

    switch (style) {
      case WaveformStyle.needle:
        return (
          barWidth: snapWidth(1.6, minPx: 3),
          barSpacing: snapWidth(2.6, minPx: 4),
        );
      case WaveformStyle.segmented:
        return (
          barWidth: snapWidth(5.4, minPx: 8),
          barSpacing: snapWidth(3.0, minPx: 4),
        );
      case WaveformStyle.dotMatrix:
        return (
          barWidth: snapEvenWidth(3.2, minPx: 6),
          barSpacing: snapWidth(3.2, minPx: 4),
        );
      case WaveformStyle.lollipop:
        return (
          barWidth: snapEvenWidth(4.2, minPx: 8),
          barSpacing: snapWidth(4.2, minPx: 6),
        );
      case WaveformStyle.oscilloscope:
      case WaveformStyle.ribbon:
      case WaveformStyle.dnaHelix:
        return (barWidth: 2.0, barSpacing: 2.0);
      case WaveformStyle.peakHold:
        return (
          barWidth: snapWidth(math.max(3.2, barWidth), minPx: 5),
          barSpacing: snapWidth(math.max(2.6, barSpacing), minPx: 4),
        );
      case WaveformStyle.stepped:
        return (
          barWidth: snapWidth(4.8, minPx: 7),
          barSpacing: snapWidth(1.4, minPx: 2),
        );
      case WaveformStyle.pulseLine:
        return (
          barWidth: snapWidth(3.4, minPx: 5),
          barSpacing: snapWidth(2.2, minPx: 3),
        );
      case WaveformStyle.constellation:
        return (
          barWidth: snapEvenWidth(4.4, minPx: 8),
          barSpacing: snapWidth(7.6, minPx: 10),
        );
      case WaveformStyle.gradientWave:
        return (
          barWidth: snapWidth(math.max(2.6, barWidth), minPx: 4),
          barSpacing: snapWidth(math.max(2.6, barSpacing), minPx: 4),
        );
      case WaveformStyle.bars:
      case WaveformStyle.mirrored:
      case WaveformStyle.bottomAligned:
      case WaveformStyle.smoothLine:
        return (
          barWidth: snapWidth(barWidth, minPx: 4),
          barSpacing: snapWidth(barSpacing, minPx: 3),
        );
    }
  }

  /// Computes layout geometry for [size], [barCount], [barWidth], and
  /// [barSpacing], snapping [startX] to an exact physical pixel boundary.
  factory WaveformGeometry.compute({
    required Size size,
    required int barCount,
    required double barWidth,
    required double barSpacing,
    double devicePixelRatio = 1.0,
  }) {
    if (barCount <= 0 || size.width <= 0) {
      return WaveformGeometry(
        startX: 0,
        totalWidth: math.max(0, size.width),
        barCount: 0,
      );
    }

    final dpr = devicePixelRatio > 0 ? devicePixelRatio : 1.0;
    final totalWidth = (barWidth + barSpacing) * barCount - barSpacing;
    final clampedWidth = math.min(totalWidth, size.width);
    final rawStartX = (size.width - clampedWidth) / 2;
    final snappedStartX = (rawStartX * dpr).roundToDouble() / dpr;

    return WaveformGeometry(
      startX: snappedStartX,
      totalWidth: clampedWidth,
      barCount: barCount,
    );
  }

  /// Converts a local horizontal coordinate [dx] to normalized progress
  /// (`0.0..1.0`), accounting for [isRtl].
  double dxToProgress(double dx, {required bool isRtl}) {
    if (totalWidth <= 0) return 0.0;
    final raw = ((dx - startX) / totalWidth).clamp(0.0, 1.0);
    return isRtl ? 1.0 - raw : raw;
  }

  /// Converts a normalized [progress] (`0.0..1.0`) to its exact x coordinate.
  double progressToDx(double progress, {required bool isRtl}) {
    final p = progress.clamp(0.0, 1.0);
    final directed = isRtl ? 1.0 - p : p;
    return startX + directed * totalWidth;
  }
}

/// Optional live motion state shared between `WaveformSlider` and
/// [WaveformPainter] so 120fps playback & breathing repaint directly on the
/// GPU layer without rebuilding any widgets or reallocating painters.
class WaveformLiveMotion {
  /// Creates a [WaveformLiveMotion].
  WaveformLiveMotion({
    this.progress = 0.0,
    this.thumbScale = 1.0,
    this.breathPhase = 0.0,
    this.breathIntensity = 0.0,
  });

  /// Live interpolated playback progress (`0.0..1.0`).
  double progress;

  /// Live animated thumb scale factor.
  double thumbScale;

  /// Monotonically increasing continuous time in seconds (`0..∞`) — never
  /// wraps at `2π`, guaranteeing 100% seamless infinite organic wave motion.
  double breathPhase;

  /// Live breathing blend intensity (`0.0..1.0`).
  double breathIntensity;

  // Persistent Gaussian envelope cache surviving parent position rebuilds.
  List<double>? _cachedEnvInput;
  int _cachedEnvCount = -1;
  double _cachedEnvSpread = -1.0;
  List<double>? _cachedEnvResult;
}

/// High-precision Liquid-Glass [CustomPainter] rendering 10 studio-grade audio
/// waveforms with:
/// - **Zero Overdraw Single-Pass Shaders:** Every bar, dot, needle, and curve
///   is drawn exactly once with a seamless horizontal gradient shader so
///   anti-aliased edges stay razor-clean with zero double-composited fringing.
/// - **Exact Physical Pixel Alignment:** Coordinates, widths, and circle radii
///   snap cleanly to [devicePixelRatio] boundaries so non-integer DPR screens
///   (such as 2.625× or 2.8125×) render every element with identical crispness.
/// - **Analytical SDF & Smooth Cubic Curves:** Direct `drawRRect`, `drawCircle`,
///   and monotone / cubic Bezier curves eliminate polygonal tessellation.
class WaveformPainter extends CustomPainter {
  /// Creates a [WaveformPainter].
  WaveformPainter({
    required this.samples,
    required this.progress,
    required this.bufferedProgress,
    required this.activeColor,
    required this.inactiveColor,
    required this.bufferedColor,
    required this.thumbColor,
    required this.thumbCenterColor,
    required this.thumbSize,
    required this.thumbScale,
    required this.thumbShape,
    required this.waveformStyle,
    required this.barWidth,
    required this.barSpacing,
    required this.barRadius,
    required this.minBarHeight,
    required this.animationProgress,
    required this.isRtl,
    this.devicePixelRatio = 1.0,
    this.activeGradientColors,
    this.hoverProgress,
    this.breathPhase = 0.0,
    this.breathIntensity = 0.0,
    this.liveMotion,
    Listenable? repaint,
  }) : super(repaint: repaint ?? AnalyticalCircleAtlas.readyNotifier) {
    AnalyticalCircleAtlas.ensureInitialized();
  }

  /// Normalized amplitude samples (`0.0..1.0`) already resampled to element count.
  final List<double> samples;

  /// Current playback progress (`0.0..1.0`).
  final double progress;

  /// Current buffered progress (`0.0..1.0`).
  final double bufferedProgress;

  /// Optional hover pointer progress (`0.0..1.0`) for desktop/web preview.
  final double? hoverProgress;

  /// Primary accent color of the played waveform region.
  final Color activeColor;

  /// Optional multi-stop horizontal gradient colors applied to the played
  /// portion of any [WaveformStyle].
  final List<Color>? activeGradientColors;

  /// Color of the unplayed waveform region.
  final Color inactiveColor;

  /// Color of the buffered (loaded but unplayed) waveform region.
  final Color bufferedColor;

  /// Primary color of the draggable thumb.
  final Color thumbColor;

  /// Contrasting specular/ring color used by thumbs.
  final Color thumbCenterColor;

  /// Base diameter/size of the thumb.
  final double thumbSize;

  /// Animated scale factor applied to the thumb during drag/tap.
  final double thumbScale;

  /// Shape of the thumb.
  final ThumbShape thumbShape;

  /// Visual rendering style of the waveform.
  final WaveformStyle waveformStyle;

  /// Width of each bar (for bar-based styles).
  final double barWidth;

  /// Horizontal gap between adjacent bars.
  final double barSpacing;

  /// Corner radius of each bar.
  final double barRadius;

  /// Minimum bar height in logical pixels so silent sections stay delicate.
  final double minBarHeight;

  /// Entrance animation progress (`0.0..1.0`).
  final double animationProgress;

  /// Whether layout flows right-to-left.
  final bool isRtl;

  /// Display physical pixel ratio used for exact pixel snapping.
  final double devicePixelRatio;

  /// Continuous elapsed time in seconds driving infinite seamless wave motion.
  final double breathPhase;

  /// Strength (`0.0..1.0`) of live subtle motion while playing.
  final double breathIntensity;

  /// Optional live motion state updated at 120fps without widget rebuilds.
  final WaveformLiveMotion? liveMotion;

  double get _liveProgress => liveMotion?.progress ?? progress;
  double get _liveThumbScale => liveMotion?.thumbScale ?? thumbScale;
  double get _liveBreathPhase => liveMotion?.breathPhase ?? breathPhase;
  double get _liveBreathIntensity =>
      liveMotion?.breathIntensity ?? breathIntensity;

  double get _dpr => devicePixelRatio > 0 ? devicePixelRatio : 1.0;

  bool get _isAnimatingY =>
      _liveBreathIntensity > 0.001 || animationProgress < 0.999;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.isEmpty || size.width <= 0 || size.height <= 0) return;
    if (animationProgress <= 0) return;

    final grid = _PixelGrid.fromCanvas(canvas, _dpr);

    final metrics = WaveformGeometry.effectiveMetrics(
      style: waveformStyle,
      barWidth: barWidth,
      barSpacing: barSpacing,
      devicePixelRatio: grid.scaleX,
    );

    final geometry = WaveformGeometry.compute(
      size: size,
      barCount: samples.length,
      barWidth: metrics.barWidth,
      barSpacing: metrics.barSpacing,
      devicePixelRatio: grid.scaleX,
    );

    switch (waveformStyle) {
      case WaveformStyle.bars:
      case WaveformStyle.bottomAligned:
      case WaveformStyle.gradientWave:
        _drawLiquidBars(canvas, size, geometry, metrics, grid);
      case WaveformStyle.mirrored:
        _drawMirroredGlass(canvas, size, geometry, metrics, grid);
      case WaveformStyle.smoothLine:
        _drawAuroraArea(canvas, size, geometry, grid);
      case WaveformStyle.needle:
        _drawOpticalNeedles(canvas, size, geometry, metrics, grid);
      case WaveformStyle.segmented:
        _drawGlassSegmentedVu(canvas, size, geometry, metrics, grid);
      case WaveformStyle.dotMatrix:
        _drawLiquidPearls(canvas, size, geometry, metrics, grid);
      case WaveformStyle.oscilloscope:
        _drawSiriHarmonics(canvas, size, geometry, grid);
      case WaveformStyle.lollipop:
        _drawGlassLollipops(canvas, size, geometry, metrics, grid);
      case WaveformStyle.ribbon:
        _drawLiquidRibbon(canvas, size, geometry, grid);
      case WaveformStyle.peakHold:
        _drawStudioPeakHold(canvas, size, geometry, metrics, grid);
      case WaveformStyle.dnaHelix:
        _drawHarmonicHelix(canvas, size, geometry, grid);
      case WaveformStyle.stepped:
        _drawSteppedArchitecture(canvas, size, geometry, grid);
      case WaveformStyle.pulseLine:
        _drawAcousticPulseLine(canvas, size, geometry, grid);
      case WaveformStyle.constellation:
        _drawStarlightConstellation(canvas, size, geometry, metrics, grid);
    }

    if (hoverProgress != null) {
      _drawHoverIndicator(canvas, size, geometry, hoverProgress!, grid);
    }

    if (thumbShape != ThumbShape.none) {
      _drawThumb(canvas, size, geometry, grid);
    }
  }

  /// Infinite, seamless organic breathing centered around the active playhead.
  /// Uses continuous monotonic time (`_liveBreathPhase`) with zero periodic
  /// modulo wrapping so the wave flows smoothly forever with zero snap/reset.
  double _breathFactor(double t) {
    final intensity = _liveBreathIntensity;
    if (intensity <= 0.001) return 1.0;
    final dist = (t - _liveProgress).abs();
    final proximity = math.exp(-dist * dist * 46.0);
    final wave = math.sin(_liveBreathPhase * 4.2 - t * 14.0);
    return 1.0 + intensity * (0.028 + 0.072 * proximity) * wave;
  }

  double _entranceAt(int index, double exactVisible, int fullyVisible) {
    if (index < fullyVisible) return 1.0;
    if (index == fullyVisible) {
      return Curves.easeOutCubic
          .transform((exactVisible - fullyVisible).clamp(0.0, 1.0));
    }
    return 0.0;
  }

  /// Derives a harmonious multi-stop Apple Music / Liquid Glass palette.
  List<Color> _resolveGradientPalette({bool iridescent = false}) {
    final custom = activeGradientColors;
    if (custom != null && custom.length >= 2) return custom;

    if (iridescent) {
      return const [
        Color(0xFF38BDF8),
        Color(0xFF818CF8),
        Color(0xFFF472B6),
        Color(0xFFFB923C),
      ];
    }

    final hsl = HSLColor.fromColor(activeColor);
    if (hsl.saturation < 0.12) {
      if (hsl.lightness > 0.7) {
        return [
          Colors.white.withValues(alpha: 0.85),
          Colors.white,
          const Color(0xFFE0E7FF),
        ];
      }
      return const [
        Color(0xFF3F3F46),
        Color(0xFF18181B),
        Color(0xFF4F46E5),
      ];
    }

    final warmStart = hsl
        .withHue((hsl.hue - 14) % 360)
        .withLightness((hsl.lightness + 0.06).clamp(0.32, 0.76))
        .toColor();
    final coolEnd = hsl
        .withHue((hsl.hue + 22) % 360)
        .withSaturation(math.min(1.0, hsl.saturation + 0.06))
        .withLightness((hsl.lightness + 0.04).clamp(0.32, 0.76))
        .toColor();
    return [warmStart, activeColor, coolEnd];
  }

  /// Samples the active spectral palette smoothly at normalized position [t].
  Color _samplePalette(List<Color> palette, double t) {
    if (palette.length == 1) return palette.first;
    final pos = t.clamp(0.0, 1.0) * (palette.length - 1);
    final lo = pos.floor();
    final hi = math.min(palette.length - 1, lo + 1);
    return Color.lerp(palette[lo], palette[hi], pos - lo) ?? palette[lo];
  }

  /// Resolves a clean per-column color at normalized position [t] (`0.0..1.0`)
  /// with smooth 1-column transition across the playhead so discrete pearls,
  /// pins, and micro-LED cells never appear sliced vertically in half.
  Color _colorAtColumn(
    double t,
    List<Color> palette, {
    double columnSpan = 0.018,
  }) {
    final p = _liveProgress.clamp(0.0, 1.0);
    final hasBuffer = bufferedProgress > p + 0.02 && bufferedProgress < 0.995;
    final buf = hasBuffer ? bufferedProgress.clamp(p, 1.0) : p;
    final afterColor = hasBuffer ? bufferedColor : inactiveColor;
    final activeCol = _samplePalette(palette, t);

    if (p <= 0.0) {
      if (hasBuffer && t <= buf) return bufferedColor;
      return inactiveColor;
    }

    final halfSpan = math.max(0.0015, columnSpan * 0.25);
    if (t <= p - halfSpan) {
      return activeCol;
    }
    if (t < p + halfSpan) {
      final frac = ((t - (p - halfSpan)) / (halfSpan * 2)).clamp(0.0, 1.0);
      return Color.lerp(activeCol, afterColor, frac) ?? activeCol;
    }
    if (hasBuffer) {
      if (t <= buf - halfSpan) return bufferedColor;
      if (t < buf + halfSpan) {
        final frac = ((t - (buf - halfSpan)) / (halfSpan * 2)).clamp(0.0, 1.0);
        return Color.lerp(bufferedColor, inactiveColor, frac) ?? bufferedColor;
      }
    }
    return inactiveColor;
  }

  /// Fast per-vertex color evaluator for 256-level analytical curves.
  Color _colorAtCurveT(
    double t,
    List<Color> palette, {
    double alphaScale = 1.0,
    double feather = 0.005,
  }) {
    final base = _colorAtColumn(t, palette, columnSpan: feather * 2.0);
    return alphaScale >= 0.999
        ? base
        : base.withValues(alpha: base.a * alphaScale);
  }

  /// Builds a SINGLE-PASS horizontal [Shader] spanning the full waveform width
  /// that seamlessly transitions from the active spectral palette (with soft
  /// wavefront luminescence) -> buffered color -> inactive color.
  ///
  /// Drawing every primitive ONCE with this shader eliminates 100% of double/
  /// triple-draw anti-aliasing fringe artifacts and vertical clip-rect seams.
  Shader _buildSinglePassShader(
    Size size,
    WaveformGeometry geometry, {
    bool iridescent = false,
    double alphaScale = 1.0,
    double featherPx = 1.8,
  }) {
    final palette = _resolveGradientPalette(iridescent: iridescent);
    final trackRect = Rect.fromLTWH(
      geometry.startX,
      0,
      math.max(1.0, geometry.totalWidth),
      size.height,
    );

    final p = _liveProgress.clamp(0.0, 1.0);
    final hasBuffer = bufferedProgress > p + 0.02 && bufferedProgress < 0.995;
    final buf = hasBuffer ? bufferedProgress.clamp(p, 1.0) : p;
    final feather =
        (featherPx / math.max(1.0, geometry.totalWidth)).clamp(0.002, 0.03);

    Color withAlpha(Color c) =>
        alphaScale >= 0.999 ? c : c.withValues(alpha: c.a * alphaScale);

    final stops = <double>[];
    final colors = <Color>[];

    void addStop(double s, Color c) {
      final clamped = s.clamp(0.0, 1.0);
      if (stops.isNotEmpty && clamped < stops.last) return;
      stops.add(clamped);
      colors.add(withAlpha(c));
    }

    if (p > 0.0) {
      // Sample active spectral palette cleanly from 0.0 to p.
      const activeSteps = 5;
      for (var i = 0; i <= activeSteps; i++) {
        final frac = i / activeSteps;
        final pos = frac * p;
        final c = _samplePalette(palette, pos);
        addStop(pos, c);
      }
    }

    final afterActiveColor = hasBuffer ? bufferedColor : inactiveColor;
    if (p > 0.0 && p < 1.0) {
      addStop(math.min(1.0, p + feather), afterActiveColor);
    } else if (p <= 0.0) {
      addStop(0.0, afterActiveColor);
    }

    if (hasBuffer) {
      addStop(math.max(stops.last, buf - feather * 0.5), bufferedColor);
      addStop(math.min(1.0, buf + feather * 1.5), inactiveColor);
    }

    if (stops.last < 1.0) {
      addStop(1.0, p >= 1.0 ? palette.last : inactiveColor);
    }

    return LinearGradient(
      begin: isRtl ? Alignment.centerRight : Alignment.centerLeft,
      end: isRtl ? Alignment.centerLeft : Alignment.centerRight,
      stops: stops,
      colors: colors,
    ).createShader(trackRect);
  }

  // ---------------------------------------------------------------------------
  // 1, 3, 9. Liquid Glass Bars / Bottom EQ / Iridescent Spectral Bars
  // ---------------------------------------------------------------------------

  void _drawLiquidBars(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    ({double barWidth, double barSpacing}) metrics,
    _PixelGrid grid,
  ) {
    final total = samples.length;
    final exactVisible = total * animationProgress;
    final fullyVisible = exactVisible.floor();
    final isBottom = waveformStyle == WaveformStyle.bottomAligned;
    final maxH = math.max(minBarHeight, size.height - 4.0);
    final bw = metrics.barWidth;
    final bs = metrics.barSpacing;
    final cap = Radius.circular(math.max(barRadius, bw / 2));
    final animateY = _isAnimatingY;

    if (isBottom) {
      final baseY = grid.snapHalfY(size.height - 0.8);
      canvas.drawLine(
        Offset(grid.snapX(geometry.startX), baseY),
        Offset(grid.snapX(geometry.startX + geometry.totalWidth), baseY),
        Paint()
          ..isAntiAlias = true
          ..color = inactiveColor.withValues(alpha: 0.60)
          ..strokeWidth = 1.0 / grid.scaleY,
      );
    }

    // Per-bar smooth liquid wavefront illumination (ZERO ragged half-split bars!).
    final paint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;
    final palette = _resolveGradientPalette(
      iridescent: waveformStyle == WaveformStyle.gradientWave,
    );
    final colSpan = total > 1 ? 1.5 / (total - 1) : 1.0;

    final bottomAnchor = grid.snapY(size.height - 1.5);
    final alignedStartX = grid.snapX(geometry.startX);
    final stride = bw + bs;

    for (var i = 0; i < total; i++) {
      final entrance = _entranceAt(i, exactVisible, fullyVisible);
      if (entrance <= 0.01) continue;

      final t = total > 1 ? i / (total - 1) : 0.5;
      final visualIndex = isRtl ? (total - 1 - i) : i;
      // Screen-space integer physical pixel X -> ZERO left/right edge AA fuzz!
      final x = grid.snapX(alignedStartX + visualIndex * stride);
      final amp =
          (samples[i].clamp(0.0, 1.0) * _breathFactor(t)).clamp(0.0, 1.0);
      final targetH = minBarHeight + amp * (maxH - minBarHeight);
      final rawH = math.max(bw, targetH * (0.28 + 0.72 * entrance));
      final h = animateY ? rawH : grid.snapH(rawH, minPx: 4);
      paint.color = _colorAtColumn(t, palette, columnSpan: colSpan);

      if (isBottom) {
        final top = animateY ? bottomAnchor - h : grid.snapY(bottomAnchor - h);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(x, top, bw, bottomAnchor - top),
            topLeft: cap,
            topRight: cap,
            bottomLeft: const Radius.circular(0.8),
            bottomRight: const Radius.circular(0.8),
          ),
          paint,
        );
      } else {
        final top = animateY
            ? (size.height - h) / 2
            : grid.snapY((size.height - h) / 2);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, top, bw, h), cap),
          paint,
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 2. Mirrored Glass Reflection (Single-Pass Upper + Single-Pass Reflection)
  // ---------------------------------------------------------------------------

  void _drawMirroredGlass(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    ({double barWidth, double barSpacing}) metrics,
    _PixelGrid grid,
  ) {
    final total = samples.length;
    final exactVisible = total * animationProgress;
    final fullyVisible = exactVisible.floor();
    final splitY = grid.snapY(size.height * 0.66);
    final gap = grid.snapH(2.0, minPx: 3);
    final halfGap = grid.snapH(gap / 2, minPx: 2);
    final maxUpper = math.max(minBarHeight, splitY - halfGap - 1.5);
    final maxLower =
        math.max(minBarHeight * 0.5, size.height - splitY - halfGap - 1.0);
    final bw = metrics.barWidth;
    final bs = metrics.barSpacing;
    final cap = Radius.circular(math.max(barRadius, bw / 2));
    final animateY = _isAnimatingY;

    final upperPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    final lowerPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    final palette = _resolveGradientPalette();
    final colSpan = total > 1 ? 1.5 / (total - 1) : 1.0;
    final alignedStartX = grid.snapX(geometry.startX);
    final stride = bw + bs;
    final upperBase = grid.snapY(splitY - halfGap);
    final lowerBase = grid.snapY(splitY + halfGap);

    for (var i = 0; i < total; i++) {
      final entrance = _entranceAt(i, exactVisible, fullyVisible);
      if (entrance <= 0.01) continue;

      final t = total > 1 ? i / (total - 1) : 0.5;
      final visualIndex = isRtl ? (total - 1 - i) : i;
      final x = grid.snapX(alignedStartX + visualIndex * stride);
      final amp =
          (samples[i].clamp(0.0, 1.0) * _breathFactor(t)).clamp(0.0, 1.0);
      final scale = 0.28 + 0.72 * entrance;
      final col = _colorAtColumn(t, palette, columnSpan: colSpan);
      upperPaint.color = col;
      lowerPaint.color = col.withValues(alpha: col.a * 0.30);

      final rawUpper = math.max(
        bw,
        (minBarHeight * 0.7 + amp * (maxUpper - minBarHeight * 0.7)) * scale,
      );
      final rawLower = math.max(
        bw * 0.8,
        (minBarHeight * 0.4 + amp * (maxLower - minBarHeight * 0.4)) * scale,
      );
      final upperH = animateY ? rawUpper : grid.snapH(rawUpper, minPx: 4);
      final lowerH = animateY ? rawLower : grid.snapH(rawLower, minPx: 3);

      final upperTop =
          animateY ? upperBase - upperH : grid.snapY(upperBase - upperH);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, upperTop, bw, upperBase - upperTop),
          topLeft: cap,
          topRight: cap,
          bottomLeft: const Radius.circular(0.8),
          bottomRight: const Radius.circular(0.8),
        ),
        upperPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, lowerBase, bw, lowerH),
          topLeft: const Radius.circular(0.8),
          topRight: const Radius.circular(0.8),
          bottomLeft: cap,
          bottomRight: cap,
        ),
        lowerPaint,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 4. SmoothLine (Direct MSAA Layered Aurora Area — Zero saveLayer!)
  // ---------------------------------------------------------------------------

  void _drawAuroraArea(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    _PixelGrid grid,
  ) {
    final count = samples.length;
    if (count < 2) return;

    final knotCount = math.min(count, 28);
    final primaryEnv = _gaussianEnvelope(samples, knotCount, spread: 0.95);
    final baselineY = grid.snapY(size.height - 1.0);
    final usableHeight = math.max(10.0, size.height - 6.0);

    final primaryPts = <Offset>[];
    final harmonicPts = <Offset>[];

    for (var i = 0; i < knotCount; i++) {
      final t = i / (knotCount - 1);
      final x = geometry.progressToDx(t, isRtl: isRtl);
      final base =
          (primaryEnv[i].clamp(0.0, 1.0) * _breathFactor(t)).clamp(0.0, 1.0);
      final h1 = (2.5 + base * (usableHeight - 2.5)) * animationProgress;
      final idx2 = (i + 2) % knotCount;
      final base2 = (primaryEnv[idx2].clamp(0.0, 1.0) * 0.70).clamp(0.0, 1.0);
      final h2 = (2.0 + base2 * (usableHeight - 4.0)) * animationProgress;

      primaryPts.add(Offset(x, baselineY - h1));
      harmonicPts.add(Offset(x, baselineY - h2));
    }

    final primaryStroke = _buildMonotoneCubicPath(primaryPts);
    final primaryArea = Path()
      ..addPath(primaryStroke, Offset.zero)
      ..lineTo(primaryPts.last.dx, baselineY)
      ..lineTo(primaryPts.first.dx, baselineY)
      ..close();

    final harmonicStroke = _buildMonotoneCubicPath(harmonicPts);
    final harmonicArea = Path()
      ..addPath(harmonicStroke, Offset.zero)
      ..lineTo(harmonicPts.last.dx, baselineY)
      ..lineTo(harmonicPts.first.dx, baselineY)
      ..close();

    // 1. Back subtle aurora veil (single pass, direct MSAA — zero saveLayer!).
    canvas.drawPath(
      harmonicArea,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.fill
        ..shader = _buildSinglePassShader(
          size,
          geometry,
          alphaScale: 0.07,
          featherPx: 2.0,
        ),
    );

    // 2. Front luminous fill with clean vertical fade directly on main MSAA surface
    //    using strictly disjoint horizontal clips (zero overdraw, zero saveLayer!).
    final p = _liveProgress.clamp(0.0, 1.0);
    final hasBuffer = bufferedProgress > p + 0.02 && bufferedProgress < 0.995;
    final playX = geometry.progressToDx(p, isRtl: isRtl);
    final bufX = geometry.progressToDx(
      hasBuffer ? bufferedProgress.clamp(p, 1.0) : p,
      isRtl: isRtl,
    );
    final fullRect = Offset.zero & size;
    final palette = _resolveGradientPalette();
    final activeFillTint = _samplePalette(palette, p * 0.65);

    void drawFillSlice(double left, double right, Color topColor) {
      if (right - left <= 0.25) return;
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(left, 0, right, size.height));
      canvas.drawPath(
        primaryArea,
        Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.fill
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              topColor,
              topColor.withValues(alpha: 0.0),
            ],
          ).createShader(fullRect),
      );
      canvas.restore();
    }

    if (!isRtl) {
      drawFillSlice(0, playX, activeFillTint.withValues(alpha: 0.22));
      if (hasBuffer) {
        drawFillSlice(playX, bufX, bufferedColor.withValues(alpha: 0.14));
        drawFillSlice(bufX, size.width, inactiveColor.withValues(alpha: 0.09));
      } else {
        drawFillSlice(playX, size.width, inactiveColor.withValues(alpha: 0.09));
      }
    } else {
      drawFillSlice(playX, size.width, activeFillTint.withValues(alpha: 0.22));
      if (hasBuffer) {
        drawFillSlice(bufX, playX, bufferedColor.withValues(alpha: 0.14));
        drawFillSlice(0, bufX, inactiveColor.withValues(alpha: 0.09));
      } else {
        drawFillSlice(0, playX, inactiveColor.withValues(alpha: 0.09));
      }
    }

    // 3. Single-pass 256-level analytical AA contour ribbon (ZERO MSAA stair-step!).
    final curvePts =
        sampleMonotoneCubicPoints(primaryPts, subdivisionsPerSegment: 6);
    final caps = AnalyticalCircleBatch();
    drawAnalyticalCurve(
      canvas: canvas,
      points: curvePts,
      strokeWidth: 2.05,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette),
      capBatch: caps,
    );
    caps.draw(canvas);
  }

  // ---------------------------------------------------------------------------
  // 5. Needle (Single-Pass Screen-Snapped Optical Filaments)
  // ---------------------------------------------------------------------------

  void _drawOpticalNeedles(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    ({double barWidth, double barSpacing}) metrics,
    _PixelGrid grid,
  ) {
    final total = samples.length;
    final exactVisible = total * animationProgress;
    final fullyVisible = exactVisible.floor();
    final centerY = grid.snapHalfY(size.height / 2);
    final maxHalf = math.max(3.0, (size.height - 4.0) / 2);
    final bw = metrics.barWidth;
    final bs = metrics.barSpacing;
    final cap = Radius.circular(bw / 2);
    final animateY = _isAnimatingY;

    // Razor-sharp 1px center axis hairline on exact pixel center (k + 0.5).
    canvas.drawLine(
      Offset(grid.snapX(geometry.startX), centerY),
      Offset(grid.snapX(geometry.startX + geometry.totalWidth), centerY),
      Paint()
        ..isAntiAlias = true
        ..color = inactiveColor.withValues(alpha: 0.52)
        ..strokeWidth = 1.0 / grid.scaleY,
    );

    final paint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    final palette = _resolveGradientPalette();
    final colSpan = total > 1 ? 1.5 / (total - 1) : 1.0;
    final alignedStartX = grid.snapX(geometry.startX);
    final stride = bw + bs;
    final centerLineY = size.height / 2;

    for (var i = 0; i < total; i++) {
      final entrance = _entranceAt(i, exactVisible, fullyVisible);
      if (entrance <= 0.01) continue;

      final t = total > 1 ? i / (total - 1) : 0.5;
      final visualIndex = isRtl ? (total - 1 - i) : i;
      final x = grid.snapX(alignedStartX + visualIndex * stride);
      final amp =
          (samples[i].clamp(0.0, 1.0) * _breathFactor(t)).clamp(0.0, 1.0);
      paint.color = _colorAtColumn(t, palette, columnSpan: colSpan);
      final rawHalf = math.max(
          bw, (1.2 + amp * (maxHalf - 1.2)) * (0.25 + 0.75 * entrance));
      final top =
          animateY ? centerLineY - rawHalf : grid.snapY(centerLineY - rawHalf);
      final bot =
          animateY ? centerLineY + rawHalf : grid.snapY(centerLineY + rawHalf);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, bw, math.max(bw, bot - top)),
          cap,
        ),
        paint,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 6. Segmented (Single-Pass Screen-Snapped Frosted Glass Micro-LED VU)
  // ---------------------------------------------------------------------------

  void _drawGlassSegmentedVu(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    ({double barWidth, double barSpacing}) metrics,
    _PixelGrid grid,
  ) {
    final total = samples.length;
    final exactVisible = total * animationProgress;
    final fullyVisible = exactVisible.floor();
    final bw = metrics.barWidth;
    final bs = metrics.barSpacing;

    final segH = grid.snapH(2.5, minPx: 4);
    final segGap = grid.snapH(2.0, minPx: 3);
    final stepY = segH + segGap;
    final maxBlocks = math.max(3, ((size.height - 2.0) / stepY).floor());
    final baselineY = grid.snapY(size.height - 1.0);
    final segRadius = Radius.circular(segH * 0.45);

    final ghostPaint = Paint()
      ..isAntiAlias = true
      ..color = inactiveColor.withValues(alpha: 0.34);

    final litPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    final palette = _resolveGradientPalette();
    final colSpan = total > 1 ? 1.0 / (total - 1) : 1.0;
    final alignedStartX = grid.snapX(geometry.startX);
    final stride = bw + bs;

    for (var i = 0; i < total; i++) {
      final entrance = _entranceAt(i, exactVisible, fullyVisible);
      final t = total > 1 ? i / (total - 1) : 0.5;
      final visualIndex = isRtl ? (total - 1 - i) : i;
      final x = grid.snapX(alignedStartX + visualIndex * stride);
      final amp =
          (samples[i].clamp(0.0, 1.0) * _breathFactor(t)).clamp(0.0, 1.0);
      final litBlocks = entrance <= 0.01
          ? 0
          : math.max(
              1, (amp * maxBlocks * entrance).round().clamp(1, maxBlocks));
      litPaint.color = _colorAtColumn(t, palette, columnSpan: colSpan);

      for (var b = 0; b < maxBlocks; b++) {
        final top = grid.snapY(baselineY - (b + 1) * segH - b * segGap);
        final rrect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, bw, segH),
          segRadius,
        );
        // Each LED cell is painted EXACTLY ONCE (either lit OR unlit ghost)!
        canvas.drawRRect(rrect, b < litBlocks ? litPaint : ghostPaint);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 7. DotMatrix (Single-Pass Screen-Snapped Analytical SDF Circles)
  // ---------------------------------------------------------------------------

  void _drawLiquidPearls(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    ({double barWidth, double barSpacing}) metrics,
    _PixelGrid grid,
  ) {
    final total = samples.length;
    final exactVisible = total * animationProgress;
    final fullyVisible = exactVisible.floor();
    final dotDia = metrics.barWidth; // Guaranteed even physical pixel diameter.
    final baseR = dotDia / 2;
    final bs = metrics.barSpacing;
    final centerY = grid.snapY(size.height / 2);

    final pitchY = grid.snapH(dotDia + 2.4, minPx: 6);
    final maxHalfDots =
        math.max(1, (((size.height - dotDia) / 2) / pitchY).floor());

    final ghostColor = inactiveColor.withValues(alpha: 0.30);
    final batch = AnalyticalCircleBatch();

    final palette = _resolveGradientPalette();
    final colSpan = total > 1 ? 1.0 / (total - 1) : 1.0;
    final ghostR = math.max(1.5 / grid.scaleX, baseR * 0.50);
    final alignedStartX = grid.snapX(geometry.startX);
    final stride = dotDia + bs;

    for (var i = 0; i < total; i++) {
      final entrance = _entranceAt(i, exactVisible, fullyVisible);
      final t = total > 1 ? i / (total - 1) : 0.5;
      final visualIndex = isRtl ? (total - 1 - i) : i;
      final cx = grid.snapX(alignedStartX + visualIndex * stride + baseR);
      final amp =
          (samples[i].clamp(0.0, 1.0) * _breathFactor(t)).clamp(0.0, 1.0);
      final exactRings = entrance <= 0.01 ? -1.0 : amp * maxHalfDots * entrance;
      final fullRings = exactRings.floor();
      final frac = exactRings - fullRings;
      final pearlColor = _colorAtColumn(t, palette, columnSpan: colSpan);

      batch.addDisc(
        cx,
        centerY,
        exactRings >= 0 ? baseR : ghostR,
        exactRings >= 0 ? pearlColor : ghostColor,
      );

      for (var r = 1; r <= maxHalfDots; r++) {
        final topY = grid.snapY(centerY - r * pitchY);
        final botY = grid.snapY(centerY + r * pitchY);

        if (r <= fullRings) {
          final radius = baseR * (1.0 - (r / (maxHalfDots + 2.0)) * 0.22);
          batch.addDisc(cx, topY, radius, pearlColor);
          batch.addDisc(cx, botY, radius, pearlColor);
        } else if (r == fullRings + 1 && frac > 0.25 && exactRings >= 0) {
          final radius = baseR * (0.48 + 0.44 * frac);
          batch.addDisc(cx, topY, radius, pearlColor);
          batch.addDisc(cx, botY, radius, pearlColor);
        } else {
          batch.addDisc(cx, topY, ghostR, ghostColor);
          batch.addDisc(cx, botY, ghostR, ghostColor);
        }
      }
    }

    // Flush all 200+ analytical SDF pearls in ONE 256-level AA GPU draw call!
    batch.draw(canvas);
  }

  // ---------------------------------------------------------------------------
  // 8. Oscilloscope (256-Level Analytical Vertex-AA C² Siri Silk Waves)
  // ---------------------------------------------------------------------------

  void _drawSiriHarmonics(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    _PixelGrid grid,
  ) {
    final count = samples.length;
    if (count < 2) return;

    final centerY = size.height / 2;
    final maxAmp = math.max(6.0, (size.height - 6.0) / 2);
    final envKnots =
        _gaussianEnvelope(samples, math.min(count, 24), spread: 1.0);
    final baseCycles = (geometry.totalWidth / 54.0).clamp(4.2, 6.8);
    final palette = _resolveGradientPalette();

    List<Offset> sampleStrand({
      required double freqMultiplier,
      required double phaseOffset,
      required double ampScale,
    }) {
      final sampleTotal =
          math.max(96, (baseCycles * freqMultiplier * 24).round());
      final pts = <Offset>[];
      for (var i = 0; i <= sampleTotal; i++) {
        final t = i / sampleTotal;
        final x = geometry.progressToDx(t, isRtl: isRtl);
        final env = _sampleLinear(envKnots, t) * _breathFactor(t);
        final edge = math.sin(t * math.pi).clamp(0.0, 1.0);
        final window = math.pow(edge, 0.48).toDouble();
        final sine = math.sin(
          t * math.pi * 2.0 * baseCycles * freqMultiplier +
              phaseOffset +
              _liveBreathPhase * (2.55 + 0.65 * freqMultiplier),
        );
        final y = centerY +
            sine * env * maxAmp * ampScale * window * animationProgress;
        pts.add(Offset(x, y));
      }
      return pts;
    }

    final pts1 =
        sampleStrand(freqMultiplier: 1.0, phaseOffset: 0.0, ampScale: 1.0);
    final pts2 =
        sampleStrand(freqMultiplier: 1.28, phaseOffset: 1.9, ampScale: 0.74);
    final pts3 =
        sampleStrand(freqMultiplier: 0.72, phaseOffset: 3.6, ampScale: 0.56);

    final caps = AnalyticalCircleBatch();
    drawAnalyticalCurve(
      canvas: canvas,
      points: pts3,
      strokeWidth: 1.15,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette, alphaScale: 0.36),
      capBatch: caps,
    );
    drawAnalyticalCurve(
      canvas: canvas,
      points: pts2,
      strokeWidth: 1.5,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette, alphaScale: 0.66),
      capBatch: caps,
    );
    drawAnalyticalCurve(
      canvas: canvas,
      points: pts1,
      strokeWidth: 2.05,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette),
      capBatch: caps,
    );
    caps.draw(canvas);
  }

  // ---------------------------------------------------------------------------
  // 10. Lollipop (Single-Pass Screen-Snapped Glass Pins + Analytical SDF Pearls)
  // ---------------------------------------------------------------------------

  void _drawGlassLollipops(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    ({double barWidth, double barSpacing}) metrics,
    _PixelGrid grid,
  ) {
    final total = samples.length;
    final exactVisible = total * animationProgress;
    final fullyVisible = exactVisible.floor();
    final centerY = grid.snapHalfY(size.height / 2);
    final bw = metrics.barWidth; // Even physical pixels.
    final bs = metrics.barSpacing;
    final nodeR = bw / 2;
    final maxHalf = math.max(nodeR + 2.0, (size.height - nodeR * 2 - 2.0) / 2);
    final animateY = _isAnimatingY;

    // Razor-sharp 1px center axis hairline on exact pixel center (k + 0.5).
    canvas.drawLine(
      Offset(grid.snapX(geometry.startX), centerY),
      Offset(grid.snapX(geometry.startX + geometry.totalWidth), centerY),
      Paint()
        ..isAntiAlias = true
        ..color = inactiveColor.withValues(alpha: 0.48)
        ..strokeWidth = 1.0 / grid.scaleY,
    );

    // Even-pixel stem width (2px or 4px) centered on integer cx -> ZERO lateral blur!
    final stemPx = (1.15 * grid.scaleX).round().clamp(2, 4);
    final evenStemPx = stemPx.isOdd ? stemPx + 1 : stemPx;
    final stemPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = evenStemPx / grid.scaleX
      ..strokeCap = StrokeCap.round;

    final pearls = AnalyticalCircleBatch();
    final palette = _resolveGradientPalette();
    final colSpan = total > 1 ? 1.0 / (total - 1) : 1.0;
    final alignedStartX = grid.snapX(geometry.startX);
    final stride = bw + bs;
    final midY = size.height / 2;

    for (var i = 0; i < total; i++) {
      final entrance = _entranceAt(i, exactVisible, fullyVisible);
      if (entrance <= 0.01) continue;

      final t = total > 1 ? i / (total - 1) : 0.5;
      final visualIndex = isRtl ? (total - 1 - i) : i;
      final cx = grid.snapX(alignedStartX + visualIndex * stride + nodeR);
      final amp =
          (samples[i].clamp(0.0, 1.0) * _breathFactor(t)).clamp(0.0, 1.0);
      final rawHalf = (nodeR * 1.1 + amp * (maxHalf - nodeR * 1.1)) *
          (0.25 + 0.75 * entrance);
      final topY = animateY ? midY - rawHalf : grid.snapY(midY - rawHalf);
      final botY = animateY ? midY + rawHalf : grid.snapY(midY + rawHalf);

      final col = _colorAtColumn(t, palette, columnSpan: colSpan);
      stemPaint.color = col.withValues(alpha: col.a * 0.62);

      canvas.drawLine(Offset(cx, topY), Offset(cx, botY), stemPaint);
      pearls.addDisc(cx, topY, nodeR, col);
      pearls.addDisc(cx, botY, nodeR, col);
    }
    pearls.draw(canvas);
  }

  // ---------------------------------------------------------------------------
  // 11. Liquid Ribbon (Symmetric Sculptural Acoustic Envelope)
  // ---------------------------------------------------------------------------

  void _drawLiquidRibbon(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    _PixelGrid grid,
  ) {
    final count = samples.length;
    if (count < 2) return;

    final knotCount = math.min(count, 32);
    final env = _gaussianEnvelope(samples, knotCount, spread: 0.88);
    final centerY = size.height * 0.5;
    final snappedAxisY = grid.snapHalfY(centerY);
    final maxHalf = math.max(5.0, (size.height - 5.0) * 0.5);

    final upperPts = <Offset>[];
    final lowerPts = <Offset>[];
    final innerUpperPts = <Offset>[];
    final innerLowerPts = <Offset>[];

    for (var i = 0; i < knotCount; i++) {
      final t = i / (knotCount - 1);
      final x = geometry.progressToDx(t, isRtl: isRtl);
      final edge = math.sin(t * math.pi).clamp(0.0, 1.0);
      final taper = 0.22 + 0.78 * math.pow(edge, 0.35).toDouble();
      final amp =
          (env[i].clamp(0.0, 1.0) * _breathFactor(t) * taper).clamp(0.0, 1.0);
      final half = (2.0 + amp * (maxHalf - 2.0)) * animationProgress;
      final ripple = 0.46 +
          0.10 *
              math.sin(
                t * math.pi * 6.0 - _liveBreathPhase * 2.8,
              );
      final innerHalf = half * ripple;

      upperPts.add(Offset(x, centerY - half));
      lowerPts.add(Offset(x, centerY + half));
      innerUpperPts.add(Offset(x, centerY - innerHalf));
      innerLowerPts.add(Offset(x, centerY + innerHalf));
    }

    final upperStroke = _buildMonotoneCubicPath(upperPts);
    final lowerReversed = _buildMonotoneCubicPath(lowerPts.reversed.toList());
    final outerEnvelope = Path()
      ..addPath(upperStroke, Offset.zero)
      ..lineTo(lowerPts.last.dx, lowerPts.last.dy)
      ..addPath(lowerReversed, Offset.zero)
      ..close();

    final upperDense =
        sampleMonotoneCubicPoints(upperPts, subdivisionsPerSegment: 6);
    final lowerDense =
        sampleMonotoneCubicPoints(lowerPts, subdivisionsPerSegment: 6);
    final innerUpperDense =
        sampleMonotoneCubicPoints(innerUpperPts, subdivisionsPerSegment: 5);
    final innerLowerDense =
        sampleMonotoneCubicPoints(innerLowerPts, subdivisionsPerSegment: 5);
    final palette = _resolveGradientPalette();

    // 1. Crisp single-pass gossamer envelope fill (zero muddy double fill).
    canvas.drawPath(
      outerEnvelope,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.fill
        ..shader = _buildSinglePassShader(
          size,
          geometry,
          alphaScale: 0.10,
          featherPx: 2.0,
        ),
    );
    drawAnalyticalCurve(
      canvas: canvas,
      points: innerUpperDense,
      strokeWidth: 0.9,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette, alphaScale: 0.30),
    );
    drawAnalyticalCurve(
      canvas: canvas,
      points: innerLowerDense,
      strokeWidth: 0.9,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette, alphaScale: 0.30),
    );

    // 2. Crisp 1px horizon axis inside the ribbon.
    canvas.drawLine(
      Offset(grid.snapX(geometry.startX), snappedAxisY),
      Offset(grid.snapX(geometry.startX + geometry.totalWidth), snappedAxisY),
      Paint()
        ..isAntiAlias = true
        ..color = inactiveColor.withValues(alpha: 0.30)
        ..strokeWidth = 1.0 / grid.scaleY,
    );

    // 3. Twin 256-level analytical AA upper & lower contour ribbons.
    final caps = AnalyticalCircleBatch();
    drawAnalyticalCurve(
      canvas: canvas,
      points: upperDense,
      strokeWidth: 1.85,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette),
      capBatch: caps,
    );
    drawAnalyticalCurve(
      canvas: canvas,
      points: lowerDense,
      strokeWidth: 1.85,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette),
      capBatch: caps,
    );
    caps.draw(canvas);
  }

  // ---------------------------------------------------------------------------
  // 12. Studio Peak Hold (Pro Mastering EQ with Suspended Peak Caps)
  // ---------------------------------------------------------------------------

  void _drawStudioPeakHold(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    ({double barWidth, double barSpacing}) metrics,
    _PixelGrid grid,
  ) {
    final total = samples.length;
    final exactVisible = total * animationProgress;
    final fullyVisible = exactVisible.floor();
    final bw = metrics.barWidth;
    final bs = metrics.barSpacing;
    final capH = grid.snapH(2.2, minPx: 4);
    final capGap = grid.snapH(2.8, minPx: 4);
    final bottomAnchor = grid.snapY(size.height - 1.2);
    final maxBarH = math.max(minBarHeight, size.height - capH - capGap - 3.5);
    final barCorner = Radius.circular(math.min(barRadius, bw * 0.45));
    final capCorner = Radius.circular(capH * 0.45);
    final animateY = _isAnimatingY;

    // Hairline studio deck baseline.
    final baseY = grid.snapHalfY(size.height - 0.6);
    canvas.drawLine(
      Offset(grid.snapX(geometry.startX), baseY),
      Offset(grid.snapX(geometry.startX + geometry.totalWidth), baseY),
      Paint()
        ..isAntiAlias = true
        ..color = inactiveColor.withValues(alpha: 0.45)
        ..strokeWidth = 1.0 / grid.scaleY,
    );

    final barPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;
    final capPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    final palette = _resolveGradientPalette();
    final colSpan = total > 1 ? 1.0 / (total - 1) : 1.0;
    final alignedStartX = grid.snapX(geometry.startX);
    final stride = bw + bs;

    for (var i = 0; i < total; i++) {
      final entrance = _entranceAt(i, exactVisible, fullyVisible);
      if (entrance <= 0.01) continue;

      final t = total > 1 ? i / (total - 1) : 0.5;
      final visualIndex = isRtl ? (total - 1 - i) : i;
      final x = grid.snapX(alignedStartX + visualIndex * stride);
      final baseAmp = samples[i].clamp(0.0, 1.0);
      final amp = (baseAmp * _breathFactor(t)).clamp(0.0, 1.0);
      final scale = 0.28 + 0.72 * entrance;
      final rawH = math.max(
          bw * 0.7, (minBarHeight + amp * (maxBarH - minBarHeight)) * scale);
      final h = animateY ? rawH : grid.snapH(rawH, minPx: 4);
      final top = animateY ? bottomAnchor - h : grid.snapY(bottomAnchor - h);

      // Gentle lingering float on peak-hold cap during live playback.
      final hoverLift = _liveBreathIntensity > 0.001
          ? _liveBreathIntensity *
              (1.2 +
                  1.8 *
                      (0.5 + 0.5 * math.sin(_liveBreathPhase * 2.2 - t * 9.5)))
          : 0.0;
      final capTop =
          (top - capGap - capH - hoverLift).clamp(0.6, bottomAnchor - capH);
      final snappedCapTop = animateY ? capTop : grid.snapY(capTop);

      final col = _colorAtColumn(t, palette, columnSpan: colSpan);
      barPaint.color = col;
      final isPlayed = t <= _liveProgress;
      capPaint.color = isPlayed
          ? (Color.lerp(col, Colors.white, 0.22) ?? col)
          : col.withValues(alpha: col.a * 0.85);

      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, top, bw, math.max(1.0, bottomAnchor - top)),
          topLeft: barCorner,
          topRight: barCorner,
          bottomLeft: const Radius.circular(0.8),
          bottomRight: const Radius.circular(0.8),
        ),
        barPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, snappedCapTop, bw, capH),
          capCorner,
        ),
        capPaint,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 13. Harmonic Helix (Bi-Phase Double Helix + Acoustic Bridge Rungs)
  // ---------------------------------------------------------------------------

  void _drawHarmonicHelix(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    _PixelGrid grid,
  ) {
    final count = samples.length;
    if (count < 2) return;

    final centerY = size.height * 0.5;
    final maxAmp = math.max(6.0, (size.height - 6.0) * 0.5);
    final envKnots =
        _gaussianEnvelope(samples, math.min(count, 24), spread: 1.0);
    final baseCycles = (geometry.totalWidth / 64.0).clamp(3.2, 5.2);
    final phaseShift = _liveBreathPhase * 2.4;

    double evalY(double t, double phaseOffset) {
      final env = _sampleLinear(envKnots, t) * _breathFactor(t);
      final edge = math.sin(t * math.pi).clamp(0.0, 1.0);
      final window = math.pow(edge, 0.42).toDouble();
      final s =
          math.sin(t * math.pi * 2.0 * baseCycles + phaseOffset + phaseShift);
      return centerY +
          s * (0.26 + 0.74 * env) * maxAmp * window * animationProgress;
    }

    final knotTotal = math.max(96, (baseCycles * 24).round());
    final ptsA = <Offset>[];
    final ptsB = <Offset>[];
    for (var i = 0; i <= knotTotal; i++) {
      final t = i / knotTotal;
      final x = geometry.progressToDx(t, isRtl: isRtl);
      ptsA.add(Offset(x, evalY(t, 0.0)));
      ptsB.add(Offset(x, evalY(t, math.pi)));
    }

    // 1. Acoustic vertical bridge rungs + 256-level analytical SDF micro-nodes.
    final rungCount = (geometry.totalWidth / 13.0).round().clamp(14, 30);
    final palette = _resolveGradientPalette();
    final rungPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 / grid.scaleX * (grid.scaleX >= 2.0 ? 2.0 : 1.0)
      ..strokeCap = StrokeCap.round;
    final nodes = AnalyticalCircleBatch();

    for (var i = 1; i < rungCount; i++) {
      final t = i / rungCount;
      final x = grid.snapX(geometry.progressToDx(t, isRtl: isRtl));
      final yA = evalY(t, 0.0);
      final yB = evalY(t, math.pi);
      if ((yA - yB).abs() < 3.5) continue;

      final col = _colorAtColumn(t, palette, columnSpan: 1.0 / rungCount);
      rungPaint.color = col.withValues(alpha: col.a * 0.46);
      canvas.drawLine(Offset(x, yA), Offset(x, yB), rungPaint);
      nodes.addDisc(x, yA, 1.85, col);
      nodes.addDisc(x, yB, 1.85, col);
    }

    // 2. Back counter-phase strand (256-level analytical vertex-AA!).
    drawAnalyticalCurve(
      canvas: canvas,
      points: ptsB,
      strokeWidth: 1.45,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette, alphaScale: 0.58),
      capBatch: nodes,
    );

    // 3. Front primary helix strand (256-level analytical vertex-AA!).
    drawAnalyticalCurve(
      canvas: canvas,
      points: ptsA,
      strokeWidth: 2.0,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette),
      capBatch: nodes,
    );

    // Flush all helix nodes & end caps in ONE 256-level SDF draw call!
    nodes.draw(canvas);
  }

  // ---------------------------------------------------------------------------
  // 14. Digital Staircase (Precision Architectural Stepped Waveform)
  // ---------------------------------------------------------------------------

  void _drawSteppedArchitecture(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    _PixelGrid grid,
  ) {
    final total = samples.length;
    if (total < 2) return;

    final baselineY = grid.snapY(size.height - 1.2);
    final usableH = math.max(8.0, size.height - 5.0);
    final stepW = geometry.totalWidth / total;
    final animateY = _isAnimatingY;

    // Subtle mid-level architectural reference line.
    final midLineY = grid.snapHalfY(baselineY - usableH * 0.5);
    canvas.drawLine(
      Offset(grid.snapX(geometry.startX), midLineY),
      Offset(grid.snapX(geometry.startX + geometry.totalWidth), midLineY),
      Paint()
        ..isAntiAlias = true
        ..color = inactiveColor.withValues(alpha: 0.22)
        ..strokeWidth = 1.0 / grid.scaleY,
    );

    final strokePath = Path();
    final fillPath = Path();
    var started = false;
    double lastX = geometry.startX;

    for (var i = 0; i < total; i++) {
      final t = total > 1 ? i / (total - 1) : 0.5;
      final visualIndex = isRtl ? (total - 1 - i) : i;
      final x0 = grid.snapX(geometry.startX + visualIndex * stepW);
      final x1 = grid.snapX(geometry.startX + (visualIndex + 1) * stepW);

      final rawAmp =
          (samples[i].clamp(0.0, 1.0) * _breathFactor(t)).clamp(0.0, 1.0);
      // Quantize cleanly into 8 crisp architectural tiers.
      final quantized = (rawAmp * 8.0).round() / 8.0;
      final amp = rawAmp * 0.25 + quantized * 0.75;
      final h = (2.0 + amp * (usableH - 2.0)) * animationProgress;
      final y = animateY ? baselineY - h : grid.snapY(baselineY - h);

      final leftX = isRtl ? x1 : x0;
      final rightX = isRtl ? x0 : x1;

      if (!started) {
        strokePath.moveTo(leftX, y);
        fillPath
          ..moveTo(leftX, baselineY)
          ..lineTo(leftX, y);
        started = true;
      } else {
        strokePath.lineTo(leftX, y);
        fillPath.lineTo(leftX, y);
      }
      strokePath.lineTo(rightX, y);
      fillPath.lineTo(rightX, y);
      lastX = rightX;
    }

    if (!started) return;
    fillPath
      ..lineTo(lastX, baselineY)
      ..close();

    // 1. Crisp subtle single-pass architectural fill.
    canvas.drawPath(
      fillPath,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.fill
        ..shader = _buildSinglePassShader(
          size,
          geometry,
          alphaScale: 0.12,
          featherPx: 1.8,
        ),
    );

    // 2. Razor-sharp orthogonal staircase contour.
    canvas.drawPath(
      strokePath,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.miter
        ..shader = _buildSinglePassShader(size, geometry, featherPx: 1.8),
    );
  }

  // ---------------------------------------------------------------------------
  // 15. Acoustic ECG (Hi-Fi Bipolar Oscillographic Impulse Trace)
  // ---------------------------------------------------------------------------

  void _drawAcousticPulseLine(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    _PixelGrid grid,
  ) {
    final total = samples.length;
    if (total < 2) return;

    final centerY = size.height * 0.5;
    final axisY = grid.snapHalfY(centerY);
    final maxHalf = math.max(5.0, (size.height - 6.0) * 0.5);

    // Studio scope reference axis + crisp ±65% calibration ticks.
    final guidePaint = Paint()
      ..isAntiAlias = true
      ..color = inactiveColor.withValues(alpha: 0.24)
      ..strokeWidth = 1.0 / grid.scaleY;
    final startX = grid.snapX(geometry.startX);
    final endX = grid.snapX(geometry.startX + geometry.totalWidth);
    canvas.drawLine(Offset(startX, axisY), Offset(endX, axisY), guidePaint);

    final tickTop = grid.snapHalfY(centerY - maxHalf * 0.65);
    final tickBot = grid.snapHalfY(centerY + maxHalf * 0.65);
    canvas.drawLine(
        Offset(startX, tickTop), Offset(startX + 6, tickTop), guidePaint);
    canvas.drawLine(
        Offset(startX, tickBot), Offset(startX + 6, tickBot), guidePaint);
    canvas.drawLine(
        Offset(endX - 6, tickTop), Offset(endX, tickTop), guidePaint);
    canvas.drawLine(
        Offset(endX - 6, tickBot), Offset(endX, tickBot), guidePaint);

    final pts = <Offset>[];
    final crests = <(Offset, double)>[];

    for (var i = 0; i < total; i++) {
      final t = i / (total - 1);
      final x = geometry.progressToDx(t, isRtl: isRtl);
      final edge = math.sin(t * math.pi).clamp(0.0, 1.0);
      final amp =
          (samples[i].clamp(0.0, 1.0) * _breathFactor(t)).clamp(0.0, 1.0);
      final sign = i.isEven ? -1.0 : 1.0;
      final y = centerY +
          sign * amp * maxHalf * (0.25 + 0.75 * edge) * animationProgress;
      pts.add(Offset(x, y));

      if (amp > 0.64 && i > 0 && i < total - 1) {
        crests.add((Offset(x, y), t));
      }
    }

    final palette = _resolveGradientPalette();
    final colSpan = total > 1 ? 1.0 / (total - 1) : 1.0;
    final circles = AnalyticalCircleBatch();

    // 1. Single 256-level analytical AA polyline (ZERO 4× MSAA diagonal sawtooth!).
    drawAnalyticalPolyline(
      canvas: canvas,
      points: pts,
      strokeWidth: 1.75,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette),
      joinBatch: circles,
    );

    // 2. 256-level analytical SDF crest rings + solid dots on major musical hits.
    for (final (pt, t) in crests) {
      final col = _colorAtColumn(t, palette, columnSpan: colSpan);
      circles.addRing(
        pt.dx,
        pt.dy,
        3.6,
        col.withValues(alpha: col.a * 0.60),
        fine: true,
      );
      circles.addDisc(pt.dx, pt.dy, 1.9, col);
    }
    circles.draw(canvas);
  }

  // ---------------------------------------------------------------------------
  // 16. Starlight Constellation (Crisp Vector Ring + Core Acoustic Nodes)
  // ---------------------------------------------------------------------------

  void _drawStarlightConstellation(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    ({double barWidth, double barSpacing}) metrics,
    _PixelGrid grid,
  ) {
    final total = samples.length;
    if (total < 2) return;

    final baselineY = grid.snapHalfY(size.height - 3.0);
    final usableH = math.max(8.0, size.height - 9.0);
    final exactVisible = total * animationProgress;
    final fullyVisible = exactVisible.floor();
    final bw = metrics.barWidth;
    final bs = metrics.barSpacing;
    final alignedStartX = grid.snapX(geometry.startX);
    final stride = bw + bs;
    final nodeR = math.min(2.2, bw * 0.48);

    // Horizon axis.
    canvas.drawLine(
      Offset(grid.snapX(geometry.startX), baselineY),
      Offset(grid.snapX(geometry.startX + geometry.totalWidth), baselineY),
      Paint()
        ..isAntiAlias = true
        ..color = inactiveColor.withValues(alpha: 0.30)
        ..strokeWidth = 1.0 / grid.scaleY,
    );

    final pts = <Offset>[];
    final tValues = <double>[];
    final entrances = <double>[];

    for (var i = 0; i < total; i++) {
      final entrance = _entranceAt(i, exactVisible, fullyVisible);
      final t = total > 1 ? i / (total - 1) : 0.5;
      final visualIndex = isRtl ? (total - 1 - i) : i;
      final cx = grid.snapX(alignedStartX + visualIndex * stride + bw * 0.5);
      final amp =
          (samples[i].clamp(0.0, 1.0) * _breathFactor(t)).clamp(0.0, 1.0);
      final h = (3.0 + amp * (usableH - 3.0)) * (0.25 + 0.75 * entrance);
      final cy = baselineY - h;
      pts.add(Offset(cx, cy));
      tValues.add(t);
      entrances.add(entrance);
    }

    final palette = _resolveGradientPalette();
    final colSpan = total > 1 ? 1.0 / (total - 1) : 1.0;

    // 1. Connecting 256-level analytical AA cubic constellation spline.
    final denseSpline = sampleSmoothCubicPoints(pts, subdivisionsPerSegment: 6);
    drawAnalyticalCurve(
      canvas: canvas,
      points: denseSpline,
      strokeWidth: 1.45,
      dpr: grid.scaleX,
      colorAt: (t) => _colorAtCurveT(t, palette, alphaScale: 0.80),
    );

    // 2. Crisp vertical drop-filaments + 256-level analytical SDF concentric rings & cores!
    final dropPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 / grid.scaleX;
    final stars = AnalyticalCircleBatch();

    for (var i = 0; i < total; i++) {
      if (entrances[i] <= 0.01) continue;
      final pt = pts[i];
      final t = tValues[i];
      final col = _colorAtColumn(t, palette, columnSpan: colSpan);

      dropPaint.color = col.withValues(alpha: col.a * 0.22);
      canvas.drawLine(pt, Offset(pt.dx, baselineY), dropPaint);

      stars.addRing(
        pt.dx,
        pt.dy,
        nodeR * 1.9,
        col.withValues(alpha: col.a * 0.55),
        fine: true,
      );
      stars.addDisc(pt.dx, pt.dy, nodeR, col);

      if (t <= _liveProgress) {
        stars.addDisc(pt.dx, pt.dy, nodeR * 0.42, Colors.white);
      }
    }
    stars.draw(canvas);
  }

  // ---------------------------------------------------------------------------
  // Math Helpers
  // ---------------------------------------------------------------------------

  List<double> _gaussianEnvelope(
    List<double> input,
    int targetCount, {
    double spread = 0.90,
  }) {
    final cache = liveMotion;
    if (cache != null &&
        identical(cache._cachedEnvInput, input) &&
        cache._cachedEnvCount == targetCount &&
        cache._cachedEnvSpread == spread &&
        cache._cachedEnvResult != null) {
      return cache._cachedEnvResult!;
    }
    if (input.length <= 2 || targetCount <= 2) {
      return List<double>.from(input);
    }
    final out = List<double>.filled(targetCount, 0.0);
    final radius = math.max(1, (input.length / targetCount).ceil());

    for (var i = 0; i < targetCount; i++) {
      final center = (i / (targetCount - 1)) * (input.length - 1);
      var weightedSum = 0.0;
      var weightTotal = 0.0;
      final start = math.max(0, center.floor() - radius * 2);
      final end = math.min(input.length - 1, center.ceil() + radius * 2);
      for (var j = start; j <= end; j++) {
        final d = (j - center) / (radius * spread);
        final w = math.exp(-0.5 * d * d);
        weightedSum += input[j].clamp(0.0, 1.0) * w;
        weightTotal += w;
      }
      out[i] = weightTotal > 0 ? weightedSum / weightTotal : 0.0;
    }
    if (cache != null) {
      cache._cachedEnvInput = input;
      cache._cachedEnvCount = targetCount;
      cache._cachedEnvSpread = spread;
      cache._cachedEnvResult = out;
    }
    return out;
  }

  double _sampleLinear(List<double> data, double t) {
    if (data.isEmpty) return 0.0;
    if (data.length == 1) return data[0];
    final pos = t.clamp(0.0, 1.0) * (data.length - 1);
    final lo = pos.floor();
    final hi = math.min(data.length - 1, lo + 1);
    final frac = pos - lo;
    return data[lo] + (data[hi] - data[lo]) * frac;
  }

  Path _buildMonotoneCubicPath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    final n = points.length;
    if (n == 2) {
      path.lineTo(points.last.dx, points.last.dy);
      return path;
    }

    final dx = List<double>.filled(n - 1, 0.0);
    final dy = List<double>.filled(n - 1, 0.0);
    final slopes = List<double>.filled(n - 1, 0.0);
    for (var i = 0; i < n - 1; i++) {
      dx[i] = points[i + 1].dx - points[i].dx;
      dy[i] = points[i + 1].dy - points[i].dy;
      slopes[i] = dx[i].abs() > 1e-6 ? dy[i] / dx[i] : 0.0;
    }

    final tangents = List<double>.filled(n, 0.0);
    tangents[0] = slopes[0];
    tangents[n - 1] = slopes[n - 2];

    for (var i = 1; i < n - 1; i++) {
      if (slopes[i - 1] * slopes[i] <= 0) {
        tangents[i] = 0.0;
      } else {
        tangents[i] = (slopes[i - 1] + slopes[i]) * 0.5;
      }
    }

    for (var i = 0; i < n - 1; i++) {
      if (slopes[i].abs() < 1e-6) {
        tangents[i] = 0.0;
        tangents[i + 1] = 0.0;
      } else {
        final a = tangents[i] / slopes[i];
        final b = tangents[i + 1] / slopes[i];
        final h = math.sqrt(a * a + b * b);
        if (h > 3.0) {
          final tau = 3.0 / h;
          tangents[i] = tau * a * slopes[i];
          tangents[i + 1] = tau * b * slopes[i];
        }
      }
    }

    for (var i = 0; i < n - 1; i++) {
      final step = dx[i] / 3.0;
      final cp1 = Offset(
        points[i].dx + step,
        points[i].dy + tangents[i] * step,
      );
      final cp2 = Offset(
        points[i + 1].dx - step,
        points[i + 1].dy - tangents[i + 1] * step,
      );
      path.cubicTo(
        cp1.dx,
        cp1.dy,
        cp2.dx,
        cp2.dy,
        points[i + 1].dx,
        points[i + 1].dy,
      );
    }

    return path;
  }

  void _drawHoverIndicator(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    double hoverRatio,
    _PixelGrid grid,
  ) {
    final x = grid.snapHalfX(geometry.progressToDx(hoverRatio, isRtl: isRtl));
    canvas.drawLine(
      Offset(x, 4),
      Offset(x, size.height - 4),
      Paint()
        ..isAntiAlias = true
        ..color = thumbColor.withValues(alpha: 0.25)
        ..strokeWidth = 1.0 / grid.scaleX
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawThumb(
    Canvas canvas,
    Size size,
    WaveformGeometry geometry,
    _PixelGrid grid,
  ) {
    final rawX = geometry.progressToDx(_liveProgress, isRtl: isRtl);
    final fade =
        Curves.easeOutCubic.transform(animationProgress.clamp(0.0, 1.0));
    final currentThumbScale = _liveThumbScale;
    final isExpanded = currentThumbScale > 1.02;

    switch (thumbShape) {
      case ThumbShape.circle:
        final radius = (thumbSize * currentThumbScale) / 2;
        final minX = geometry.startX + radius;
        final maxX =
            math.max(minX, geometry.startX + geometry.totalWidth - radius);
        final cx = rawX.clamp(minX, maxX).toDouble();
        final cy = waveformStyle == WaveformStyle.smoothLine ||
                waveformStyle == WaveformStyle.segmented ||
                waveformStyle == WaveformStyle.bottomAligned ||
                waveformStyle == WaveformStyle.peakHold ||
                waveformStyle == WaveformStyle.stepped ||
                waveformStyle == WaveformStyle.constellation
            ? size.height - 2.0 - radius * 0.55
            : size.height / 2;

        // 256-level analytical SDF thumb discs (ZERO 4× MSAA octagon edges!).
        final thumbBatch = AnalyticalCircleBatch()
          ..addDisc(
            cx,
            cy,
            radius + (isExpanded ? 3.5 : 2.0),
            activeColor.withValues(alpha: (isExpanded ? 0.22 : 0.14) * fade),
          )
          ..addDisc(
              cx, cy, radius, thumbCenterColor.withValues(alpha: 0.96 * fade))
          ..addDisc(
            cx,
            cy,
            (radius - 2.0).clamp(2.2, radius),
            thumbColor.withValues(alpha: fade),
          );
        thumbBatch.draw(canvas);

      case ThumbShape.verticalBar:
        final w =
            grid.snapW((2.0 * currentThumbScale).clamp(1.8, 3.0), minPx: 4);
        final minX = geometry.startX + w / 2;
        final maxX =
            math.max(minX, geometry.startX + geometry.totalWidth - w / 2);
        // Sub-pixel continuous cx during playback for butter-smooth 120fps glide.
        final cx = _isAnimatingY
            ? rawX.clamp(minX, maxX).toDouble()
            : grid.snapX(rawX.clamp(minX, maxX).toDouble());
        final h = size.height * (isExpanded ? 0.98 : 0.86);
        final rect = Rect.fromCenter(
          center: Offset(cx, size.height / 2),
          width: w,
          height: h,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(w / 2)),
          Paint()
            ..isAntiAlias = true
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                thumbColor.withValues(alpha: 0.18 * fade),
                thumbColor.withValues(alpha: 0.96 * fade),
                thumbColor.withValues(alpha: 0.18 * fade),
              ],
            ).createShader(rect),
        );

      case ThumbShape.roundedBar:
        final w =
            grid.snapW((3.0 * currentThumbScale).clamp(2.8, 4.2), minPx: 6);
        final minX = geometry.startX + w / 2;
        final maxX =
            math.max(minX, geometry.startX + geometry.totalWidth - w / 2);
        final cx = _isAnimatingY
            ? rawX.clamp(minX, maxX).toDouble()
            : grid.snapX(rawX.clamp(minX, maxX).toDouble());
        final rect = Rect.fromCenter(
          center: Offset(cx, size.height / 2),
          width: w,
          height: size.height * 0.84,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(w / 2)),
          Paint()
            ..isAntiAlias = true
            ..color = thumbColor.withValues(alpha: 0.92 * fade),
        );

      case ThumbShape.none:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.bufferedProgress != bufferedProgress ||
        oldDelegate.hoverProgress != hoverProgress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor ||
        oldDelegate.bufferedColor != bufferedColor ||
        oldDelegate.thumbColor != thumbColor ||
        oldDelegate.thumbCenterColor != thumbCenterColor ||
        oldDelegate.thumbSize != thumbSize ||
        oldDelegate.thumbScale != thumbScale ||
        oldDelegate.thumbShape != thumbShape ||
        oldDelegate.waveformStyle != waveformStyle ||
        oldDelegate.barWidth != barWidth ||
        oldDelegate.barSpacing != barSpacing ||
        oldDelegate.barRadius != barRadius ||
        oldDelegate.minBarHeight != minBarHeight ||
        oldDelegate.animationProgress != animationProgress ||
        oldDelegate.isRtl != isRtl ||
        oldDelegate.devicePixelRatio != devicePixelRatio ||
        oldDelegate.breathPhase != breathPhase ||
        oldDelegate.breathIntensity != breathIntensity ||
        oldDelegate.liveMotion != liveMotion ||
        !listEquals(oldDelegate.activeGradientColors, activeGradientColors) ||
        !listEquals(oldDelegate.samples, samples);
  }
}

/// Screen-space physical pixel grid derived from the active [Canvas] transform.
///
/// Accounts for parent padding, borders, and fractional DPR scales so every
/// vertical bar wall, needle, LED cell, and hairline aligns to an exact
/// physical display pixel (eliminating sub-pixel lateral blur).
class _PixelGrid {
  const _PixelGrid({
    required this.scaleX,
    required this.scaleY,
    required this.tx,
    required this.ty,
  });

  factory _PixelGrid.fromCanvas(Canvas canvas, double fallbackDpr) {
    final dpr = fallbackDpr > 0 ? fallbackDpr : 1.0;
    final m = canvas.getTransform();
    // Flutter's Canvas.getTransform() is recorded in logical pixels inside the
    // PictureLayer; multiply by devicePixelRatio to obtain true physical screen
    // coordinates so parent borders/paddings (e.g. 33.0dp * 2.8125 = 92.8125px)
    // cancel out to exact .0000 integer display pixels.
    if (m.length >= 16 &&
        m[1].abs() < 1e-4 &&
        m[4].abs() < 1e-4 &&
        m[0] > 0.1 &&
        m[5] > 0.1) {
      return _PixelGrid(
        scaleX: m[0] * dpr,
        scaleY: m[5] * dpr,
        tx: m[12] * dpr,
        ty: m[13] * dpr,
      );
    }
    return _PixelGrid(scaleX: dpr, scaleY: dpr, tx: 0.0, ty: 0.0);
  }

  final double scaleX;
  final double scaleY;
  final double tx;
  final double ty;

  double snapX(double x) => ((x * scaleX + tx).roundToDouble() - tx) / scaleX;

  double snapY(double y) => ((y * scaleY + ty).roundToDouble() - ty) / scaleY;

  double snapHalfX(double x) =>
      (((x * scaleX + tx) - 0.5).roundToDouble() + 0.5 - tx) / scaleX;

  double snapHalfY(double y) =>
      (((y * scaleY + ty) - 0.5).roundToDouble() + 0.5 - ty) / scaleY;

  double snapW(double w, {int minPx = 1}) =>
      math.max(minPx, (w * scaleX).round()) / scaleX;

  double snapH(double h, {int minPx = 1}) =>
      math.max(minPx, (h * scaleY).round()) / scaleY;
}
