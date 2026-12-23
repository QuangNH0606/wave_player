// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'dart:math' as math;
import 'dart:ui' show Picture, PictureRecorder;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'analytical_aa.dart';

/// Collector pressing visual styles for [WaveVinylDisc] and
/// `WaveformPlayerLayout.vinyl`.
enum VinylDiscStyle {
  /// 180g deep obsidian black audiophile pressing with studio hourglass sheen,
  /// brushed titanium hardware, and classic crimson-gold label.
  classicBlack,

  /// Limited-edition backlit translucent cognac-amber & 24K champagne-gold
  /// audiophile pressing with obsidian-gold label and brushed brass tonearm.
  amberGold,

  /// iOS 26 translucent smoked-crystal Liquid Glass pressing with iridescent
  /// prism rim refraction and mirror-chrome hardware.
  liquidGlass,

  /// Deep translucent smoked emerald / British racing jade 180g pressing with
  /// warm antique-brass hardware and vintage cream jazz label.
  emeraldSmoke,

  /// Organic marbled sakura-rose, pearl-blush, and mulberry collector's swirl
  /// pressing with rose-gold foil label and rose-titanium hardware.
  rosePearl,

  /// Spatial Audio midnight holographic picture disc with counter-phase
  /// spectral diffraction grooves and anodized dark-chrome hub.
  holographic,
}

/// Responsive form-factor variants for `WaveformPlayerLayout.vinyl`.
enum VinylLayoutStyle {
  /// Full vertical audiophile turntable deck with hero spinning platter,
  /// articulated tonearm, waveform scrubber, dual timestamps, and transport bar.
  turntable,

  /// Compact 1:1 square collector vinyl tile ideal for grids, album cards, and
  /// square widgets — automatically adapts proportions to any container width.
  square,

  /// Wide rectangular sleeve & turntable banner with spinning vinyl on the
  /// left and metadata, live waveform, and transport controls on the right.
  horizontal,

  /// Slim rectangular floating mini-player bar with spinning mini vinyl,
  /// compact title, live waveform, duration, and play control.
  miniBar,
}

/// Photorealistic, 120fps animated audiophile vinyl turntable widget with:
/// - **True Direct-Drive Physics:** smooth spin-up motor torque and platter
///   coast-down inertia synchronized to [playbackSpeed].
/// - **Optical Studio Realism:** 60+ pixel-aligned micro-grooves divided into
///   4 tonal LP track bands, embossed label pressing ring, rotating Technics-
///   style stroboscope platter dots, and stationary dual-cone anisotropic
///   studio softbox reflections.
/// - **2-Stage Articulated Tonearm:** machined gimbal housing with hex screws,
///   anti-skate dial, counterweight, physical armrest cradle, Ortofon-style
///   headshell, and cueing lift/swing/drop physics that tracks [progress]
///   from outer lead-in (`0.86 R`) to inner run-out (`0.45 R`).
class WaveVinylDisc extends StatefulWidget {
  /// Creates a [WaveVinylDisc].
  const WaveVinylDisc({
    super.key,
    this.isPlaying = false,
    this.progress = 0.0,
    this.playbackSpeed = 1.0,
    this.size,
    this.style = VinylDiscStyle.classicBlack,
    this.showTonearm = true,
    this.isDarkBackdrop,
    this.enableHaptics = true,
    this.accentColor,
    this.centerArtwork,
    this.labelTitle,
    this.labelSubtitle,
    this.onTap,
  });

  /// Whether the turntable platter is actively spinning.
  final bool isPlaying;

  /// Normalized playback progress (`0.0..1.0`) used by the articulated tonearm
  /// to track smoothly from the outer lead-in groove to the inner run-out.
  final double progress;

  /// Playback speed multiplier (`1.0` = authentic 33⅓ RPM feel).
  final double playbackSpeed;

  /// Optional preferred diameter of the vinyl record in logical pixels.
  ///
  /// When omitted (`null`), the disc automatically fills available parent
  /// constraints while preserving turntable aspect ratio. When provided, it
  /// still scales down gracefully if parent constraints are tighter so the
  /// widget never overflows.
  final double? size;

  /// Collector pressing visual style.
  final VinylDiscStyle style;

  /// Whether to render the precision articulated tonearm & armrest assembly.
  final bool showTonearm;

  /// Optional override telling the platter bezel, strobe lamp, and shadows
  /// whether the disc sits on a dark turntable plinth (`true`) or light glass
  /// surface (`false`). Defaults to `Theme.of(context).brightness == Brightness.dark`.
  final bool? isDarkBackdrop;

  /// Whether tapping the vinyl emits a subtle mechanical haptic click.
  final bool enableHaptics;

  /// Optional accent tint used for stylus glint, strobe glow, and ambient halo.
  final Color? accentColor;

  /// Optional custom circular artwork displayed inside the spinning center
  /// label (with the machined spindle overlaid cleanly in the center).
  final Widget? centerArtwork;

  /// Optional short title printed onto the spinning vinyl center label.
  final String? labelTitle;

  /// Optional short subtitle (e.g. `33⅓ RPM`) printed onto the center label.
  final String? labelSubtitle;

  /// Optional tap callback (for example to toggle play/pause).
  final VoidCallback? onTap;

  @override
  State<WaveVinylDisc> createState() => _WaveVinylDiscState();
}

class _WaveVinylDiscState extends State<WaveVinylDisc>
    with SingleTickerProviderStateMixin {
  // Smooth, hypnotic 33⅓ RPM visual cadence (~2.05 rad/s at 1.0x).
  static const double _baseAngularVelocity = 2.05;

  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  double _angle = 0.0;
  double _angularVelocity = 0.0;
  double _armSwing = 0.0; // 0.0 = over armrest, 1.0 = over music groove
  double _armDrop = 0.0; // 0.0 = lifted in air, 1.0 = stylus settled on groove
  double _armProgress = 0.0; // Smoothed groove tracking progress (0.0..1.0)
  final ValueNotifier<int> _frameTick = ValueNotifier<int>(0);
  late final Listenable _platterRepaint;
  final _VinylLiveState _live = _VinylLiveState();

  @override
  void initState() {
    super.initState();
    AnalyticalCircleAtlas.ensureInitialized();
    _platterRepaint = Listenable.merge([
      _frameTick,
      AnalyticalCircleAtlas.readyNotifier,
    ]);
    _armProgress = widget.progress.clamp(0.0, 1.0);
    _armSwing = widget.isPlaying ? 1.0 : 0.0;
    _armDrop = widget.isPlaying ? 1.0 : 0.0;
    _angularVelocity =
        widget.isPlaying ? _baseAngularVelocity * widget.playbackSpeed : 0.0;
    _syncLiveState();
    _ticker = createTicker(_onTick);
    _syncTicker();
  }

  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _angularVelocity = 0.0;
    _syncTicker();
  }

  bool get _spins => widget.isPlaying && !_reduceMotion;

  void _syncLiveState() {
    _live
      ..angle = _angle
      ..spinIntensity =
          (_angularVelocity / _baseAngularVelocity).clamp(0.0, 1.4)
      ..armSwing = _armSwing
      ..armDrop = _armDrop
      ..armProgress = _armProgress;
  }

  @override
  void didUpdateWidget(covariant WaveVinylDisc oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying ||
        widget.progress != oldWidget.progress ||
        widget.playbackSpeed != oldWidget.playbackSpeed) {
      _syncTicker();
    }
  }

  bool get _needsAnimation {
    final targetVel =
        _spins ? _baseAngularVelocity * widget.playbackSpeed : 0.0;
    final targetSwing = widget.isPlaying ? 1.0 : 0.0;
    final targetDrop = widget.isPlaying ? 1.0 : 0.0;
    final targetProg = widget.progress.clamp(0.0, 1.0);
    return _spins ||
        (_angularVelocity - targetVel).abs() > 0.006 ||
        (_armSwing - targetSwing).abs() > 0.003 ||
        (_armDrop - targetDrop).abs() > 0.003 ||
        (_armProgress - targetProg).abs() > 0.0015;
  }

  void _syncTicker() {
    if (_needsAnimation && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    } else if (!_needsAnimation && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    if (!mounted) return;
    final dtSec = _lastElapsed == Duration.zero
        ? 1 / 120.0
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    // 1. Direct-drive torque acceleration & heavy-platter coast-down inertia.
    final targetVel =
        _spins ? _baseAngularVelocity * widget.playbackSpeed : 0.0;
    final inertiaRate = widget.isPlaying ? 4.4 : 2.6;
    _angularVelocity +=
        (targetVel - _angularVelocity) * (dtSec * inertiaRate).clamp(0.0, 1.0);
    if (!widget.isPlaying && _angularVelocity.abs() < 0.005) {
      _angularVelocity = 0.0;
    }
    _angle += _angularVelocity * dtSec;

    // 2. Two-stage cueing physics:
    //    - Playing: swing onto groove first, then gently lower stylus onto vinyl.
    //    - Pausing: lift stylus first, then glide smoothly back to armrest clip.
    if (widget.isPlaying) {
      _armSwing += (1.0 - _armSwing) * (dtSec * 7.2).clamp(0.0, 1.0);
      if (_armSwing > 0.82) {
        _armDrop += (1.0 - _armDrop) * (dtSec * 9.5).clamp(0.0, 1.0);
      } else {
        _armDrop += (0.0 - _armDrop) * (dtSec * 12.0).clamp(0.0, 1.0);
      }
    } else {
      _armDrop += (0.0 - _armDrop) * (dtSec * 12.0).clamp(0.0, 1.0);
      if (_armDrop < 0.30) {
        _armSwing += (0.0 - _armSwing) * (dtSec * 6.5).clamp(0.0, 1.0);
      }
    }
    final targetArm = widget.isPlaying ? 1.0 : 0.0;
    if ((targetArm - _armSwing).abs() < 0.002) {
      _armSwing = targetArm;
    }
    if ((targetArm - _armDrop).abs() < 0.002) {
      _armDrop = targetArm;
    }

    // 3. Smooth groove tracking as playback progresses or user scrubs waveform.
    final targetProg = widget.progress.clamp(0.0, 1.0);
    _armProgress +=
        (targetProg - _armProgress) * (dtSec * 14.0).clamp(0.0, 1.0);
    if ((targetProg - _armProgress).abs() < 0.001) {
      _armProgress = targetProg;
    }

    _syncLiveState();
    _frameTick.value++;

    if (!_needsAnimation) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frameTick.dispose();
    _live.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final isDark = widget.isDarkBackdrop ??
        Theme.of(context).brightness == Brightness.dark;
    final accent = widget.accentColor ?? _defaultAccentFor(widget.style);

    return LayoutBuilder(
      builder: (context, constraints) {
        final widthFactor = widget.showTonearm ? 1.28 : 1.0;
        final padW = widget.showTonearm ? 0.0 : 12.0;
        final padH = widget.showTonearm ? 14.0 : 12.0;

        // Resolve responsive disc diameter cleanly against both width & height
        // constraints so WaveVinylDisc NEVER overflows any container!
        var discSize = widget.size ?? 196.0;
        if (constraints.hasBoundedWidth && constraints.maxWidth.isFinite) {
          final maxByWidth =
              math.max(24.0, (constraints.maxWidth - padW) / widthFactor);
          discSize =
              widget.size == null ? maxByWidth : math.min(discSize, maxByWidth);
        }
        if (constraints.hasBoundedHeight && constraints.maxHeight.isFinite) {
          final maxByHeight = math.max(24.0, constraints.maxHeight - padH);
          discSize = widget.size == null
              ? math.min(discSize, maxByHeight)
              : math.min(discSize, maxByHeight);
        }
        discSize = discSize.clamp(24.0, 560.0);

        final effectivePadW = widget.showTonearm
            ? 0.0
            : math.min(12.0, math.max(4.0, discSize * 0.10));
        final effectivePadH = math.min(14.0, math.max(4.0, discSize * 0.10));
        final totalWidth =
            widget.showTonearm ? discSize * 1.28 : discSize + effectivePadW;
        final totalHeight = discSize + effectivePadH;
        final discCenter = Offset(
          widget.showTonearm ? discSize * 0.525 : totalWidth / 2,
          totalHeight / 2,
        );
        final labelDiameter = discSize * 0.342;

        // Spinning repaints every frame; keep that out of the parent's layer.
        Widget content = RepaintBoundary(
          child: SizedBox(
            width: totalWidth,
            height: totalHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _VinylPlatterPainter(
                      discCenter: discCenter,
                      radius: discSize / 2,
                      live: _live,
                      style: widget.style,
                      accent: accent,
                      dpr: dpr,
                      isDarkSurface: isDark,
                      hasCustomArtwork: widget.centerArtwork != null,
                      labelTitle: widget.labelTitle,
                      labelSubtitle: widget.labelSubtitle,
                      repaint: _platterRepaint,
                    ),
                  ),
                ),
                if (widget.centerArtwork != null)
                  Positioned(
                    left: discCenter.dx - labelDiameter / 2,
                    top: discCenter.dy - labelDiameter / 2,
                    width: labelDiameter,
                    height: labelDiameter,
                    child: AnimatedBuilder(
                      animation: _frameTick,
                      child: ClipOval(child: widget.centerArtwork),
                      builder: (context, child) => Transform.rotate(
                        angle: _live.angle,
                        child: child,
                      ),
                    ),
                  ),
                if (widget.centerArtwork != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SpindleOverlayPainter(
                          discCenter: discCenter,
                          radius: discSize / 2,
                          style: widget.style,
                        ),
                      ),
                    ),
                  ),
                if (widget.showTonearm)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _TonearmPainter(
                          discCenter: discCenter,
                          discRadius: discSize / 2,
                          live: _live,
                          style: widget.style,
                          accent: accent,
                          isDarkSurface: isDark,
                          dpr: dpr,
                          repaint: _platterRepaint,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );

        if (widget.onTap != null) {
          content = MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                if (widget.enableHaptics) {
                  HapticFeedback.lightImpact();
                }
                widget.onTap!();
              },
              child: content,
            ),
          );
        }

        return Semantics(
          label: 'Vinyl turntable record',
          value: widget.isPlaying ? 'Spinning' : 'Stopped',
          button: widget.onTap != null,
          child: content,
        );
      },
    );
  }

  static Color _defaultAccentFor(VinylDiscStyle style) {
    return switch (style) {
      VinylDiscStyle.classicBlack => const Color(0xFFFA2D48),
      VinylDiscStyle.amberGold => const Color(0xFFF5B73B),
      VinylDiscStyle.liquidGlass => const Color(0xFF6366F1),
      VinylDiscStyle.emeraldSmoke => const Color(0xFF10B981),
      VinylDiscStyle.rosePearl => const Color(0xFFEC4899),
      VinylDiscStyle.holographic => const Color(0xFF38BDF8),
    };
  }
}

class _VinylLiveState {
  double angle = 0.0;
  double spinIntensity = 0.0;
  double armSwing = 0.0;
  double armDrop = 0.0;
  double armProgress = 0.0;

  // Recorded drawing commands of layers whose pixels do not depend on playback.
  // Replaying them avoids rebuilding dozens of gradients on every frame.
  final Map<String, (Object, Picture)> _layers = {};

  /// Draws [layer] from cache, recording it again only when [key] changes.
  void drawLayer(
    Canvas canvas,
    String layer,
    Object key,
    void Function(Canvas canvas) record,
  ) {
    var entry = _layers[layer];
    if (entry == null || entry.$1 != key) {
      entry?.$2.dispose();
      final recorder = PictureRecorder();
      record(Canvas(recorder));
      entry = (key, recorder.endRecording());
      _layers[layer] = entry;
    }
    canvas.drawPicture(entry.$2);
  }

  void dispose() {
    for (final (_, picture) in _layers.values) {
      picture.dispose();
    }
    _layers.clear();
  }
}

class _VinylPlatterPainter extends CustomPainter {
  const _VinylPlatterPainter({
    required this.discCenter,
    required this.radius,
    required this.live,
    required this.style,
    required this.accent,
    required this.dpr,
    required this.isDarkSurface,
    required this.hasCustomArtwork,
    this.labelTitle,
    this.labelSubtitle,
    super.repaint,
  });

  final Offset discCenter;
  final double radius;
  final _VinylLiveState live;
  final VinylDiscStyle style;
  final Color accent;
  final double dpr;
  final bool isDarkSurface;
  final bool hasCustomArtwork;
  final String? labelTitle;
  final String? labelSubtitle;

  double get angle => live.angle;
  double get spinIntensity => live.spinIntensity;
  double get stylusDropped => live.armDrop;
  double get trackProgress => live.armProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final safeDpr = dpr > 0 ? dpr : 1.0;
    final hairline = 1.0 / safeDpr;
    final discRect = Rect.fromCircle(center: discCenter, radius: radius);
    final layerKey = (style, isDarkSurface, discCenter, radius);

    // 1. Recessed turntable cavity, machined aluminum platter & rotating strobe dots.
    _drawPlatterWellAndStrobe(canvas, hairline);

    // 2. Collector vinyl body rendered WITHOUT a 1-bit stencil clipPath!
    //    Analytical RadialGradient shaders give 256-level per-pixel AA even
    //    on 4x MSAA Impeller Vulkan GPUs.
    canvas.save();
    canvas.translate(discCenter.dx, discCenter.dy);
    canvas.rotate(angle);
    canvas.translate(-discCenter.dx, -discCenter.dy);
    live.drawLayer(
      canvas,
      'substrate',
      layerKey,
      (c) => _drawRotatingVinylSubstrate(c, discRect),
    );
    canvas.restore();

    // 2b. Analytical GPU RadialGradient micro-grooves & 4 tonal LP track bands.
    live.drawLayer(
      canvas,
      'grooves',
      layerKey,
      (c) => _drawAnalyticalMicroGrooves(c, discRect),
    );

    // 2c. Stationary dual-cone anisotropic studio softbox reflections.
    _drawAnisotropicStudioSheen(canvas, discRect);

    // 2d. Subtle illuminated groove arc glint beneath active stylus needle.
    if (stylusDropped > 0.25 && radius >= 60) {
      _drawActiveGrooveGlint(canvas, hairline);
    }

    // 2e. Analytical outer beveled vinyl edge & smooth perimeter AA.
    live.drawLayer(
      canvas,
      'bevel',
      layerKey,
      (c) => _drawOuterBevel(c, discRect),
    );

    // 2f. Rotating paper/foil center record label with analytical foil rings.
    if (!hasCustomArtwork) {
      canvas.save();
      canvas.translate(discCenter.dx, discCenter.dy);
      canvas.rotate(angle);
      canvas.translate(-discCenter.dx, -discCenter.dy);
      live.drawLayer(
        canvas,
        'label',
        (layerKey, labelTitle, labelSubtitle),
        _drawCenterLabel,
      );
      canvas.restore();

      // Stationary studio overhead sheen & analytical embossed press-ring.
      // 3. Machined 3D metallic center spindle (stationary specular highlight).
      live.drawLayer(canvas, 'spindle', layerKey, (c) {
        _drawStationaryLabelLighting(c);
        _drawMachinedSpindle(c, discCenter, radius, style);
      });
    }
  }

  void _drawPlatterWellAndStrobe(Canvas canvas, double hairline) {
    final isLargeDeck = radius >= 64.0;
    final platterPad = isLargeDeck ? 4.6 : 2.0;
    final platterR = radius + platterPad;

    // Soft radial ambient glow beneath platter while spinning.
    final glowAlpha =
        (isDarkSurface ? 0.24 : 0.12) * (0.40 + 0.60 * spinIntensity);
    final glowRadius = platterR * 1.18;
    canvas.drawCircle(
      discCenter + Offset(0, radius * 0.03),
      glowRadius,
      Paint()
        ..isAntiAlias = true
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: glowAlpha),
            accent.withValues(alpha: glowAlpha * 0.30),
            Colors.transparent,
          ],
          stops: const [0.58, 0.82, 1.0],
        ).createShader(
          Rect.fromCircle(
            center: discCenter + Offset(0, radius * 0.03),
            radius: glowRadius,
          ),
        ),
    );

    // Recessed plinth cavity shadow (gives genuine sunken hardware depth!).
    final shadowCenter = discCenter + Offset(0, isLargeDeck ? 4.0 : 2.0);
    final shadowR = platterR + (isLargeDeck ? 5.5 : 2.5);
    canvas.drawCircle(
      shadowCenter,
      shadowR,
      Paint()
        ..isAntiAlias = true
        ..shader = RadialGradient(
          colors: [
            Colors.black.withValues(alpha: isDarkSurface ? 0.65 : 0.22),
            Colors.black.withValues(alpha: isDarkSurface ? 0.28 : 0.08),
            Colors.transparent,
          ],
          stops: const [0.80, 0.92, 1.0],
        ).createShader(Rect.fromCircle(center: shadowCenter, radius: shadowR)),
    );

    // Outer recessed plinth bevel lip (for full-size deck).
    if (isLargeDeck) {
      final wellR = platterR + 1.8;
      canvas.drawCircle(
        discCenter,
        wellR,
        Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDarkSurface
                ? [
                    Colors.black.withValues(alpha: 0.72),
                    Colors.white.withValues(alpha: 0.12),
                  ]
                : [
                    Colors.black.withValues(alpha: 0.10),
                    Colors.white.withValues(alpha: 0.90),
                  ],
          ).createShader(Rect.fromCircle(center: discCenter, radius: wellR)),
      );
    }

    // Machined metallic platter edge matched to pressing hardware finish.
    final platterRect = Rect.fromCircle(center: discCenter, radius: platterR);
    final rimColors = isDarkSurface
        ? switch (style) {
            VinylDiscStyle.amberGold => const [
                Color(0xFF8C6429),
                Color(0xFF241A0D),
                Color(0xFF5D4119),
              ],
            VinylDiscStyle.emeraldSmoke => const [
                Color(0xFF5C6E52),
                Color(0xFF141E18),
                Color(0xFF3E4E3B),
              ],
            VinylDiscStyle.rosePearl => const [
                Color(0xFF75405C),
                Color(0xFF21121B),
                Color(0xFF522B40),
              ],
            VinylDiscStyle.holographic => const [
                Color(0xFF52627A),
                Color(0xFF131829),
                Color(0xFF37435A),
              ],
            _ => const [
                Color(0xFF505668),
                Color(0xFF181A22),
                Color(0xFF353A4A),
              ],
          }
        : const [Color(0xFFFFFFFF), Color(0xFFD2D8E4), Color(0xFFF6F8FC)];

    canvas.drawCircle(
      discCenter,
      platterR,
      Paint()
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: rimColors,
        ).createShader(platterRect),
    );

    // Technics-inspired precision rotating stroboscope dots along platter bevel!
    if (isLargeDeck) {
      const dotCount = 72;
      final dotOrbitR = radius + platterPad * 0.54;
      final dotR = math.max(0.75, platterPad * 0.19);
      final dotColor = isDarkSurface
          ? (style == VinylDiscStyle.amberGold ||
                  style == VinylDiscStyle.emeraldSmoke
              ? const Color(0xFFFFE5A3)
              : const Color(0xFFE2E8F0))
          : const Color(0xFF64748B);
      final strobeBatch = AnalyticalCircleBatch();

      for (var i = 0; i < dotCount; i++) {
        final theta = angle + (i / dotCount) * math.pi * 2;
        // Directional studio catchlight makes dots shimmer naturally as they spin!
        final lightFactor = 0.32 + 0.68 * (0.5 + 0.5 * math.cos(theta + 0.85));
        final px = discCenter.dx + math.cos(theta) * dotOrbitR;
        final py = discCenter.dy + math.sin(theta) * dotOrbitR;
        strobeBatch.addDisc(
          px,
          py,
          dotR,
          dotColor.withValues(
            alpha: (isDarkSurface ? 0.58 : 0.42) * lightFactor,
          ),
        );
      }

      // Subtle warm strobe pilot LED jewel at lower-left platter perimeter (7:30 o'clock).
      final lampPos = Offset(
        discCenter.dx - (platterR + 10.5) * 0.72,
        discCenter.dy + (platterR + 10.5) * 0.69,
      );
      final ledActive = 0.25 + 0.75 * spinIntensity;
      canvas.drawCircle(
        lampPos,
        7.5,
        Paint()
          ..isAntiAlias = true
          ..shader = RadialGradient(
            colors: [
              accent.withValues(alpha: 0.42 * ledActive),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: lampPos, radius: 7.5)),
      );
      strobeBatch
        ..addDisc(
          lampPos.dx,
          lampPos.dy,
          2.1,
          Color.lerp(
                isDarkSurface
                    ? const Color(0xFF2B2E3B)
                    : const Color(0xFFCBD5E1),
                accent,
                ledActive,
              ) ??
              accent,
        )
        ..addDisc(
          lampPos.dx - 0.5,
          lampPos.dy - 0.5,
          0.75,
          Colors.white.withValues(alpha: 0.75 * ledActive),
        )
        ..draw(canvas);
    }

    canvas.drawCircle(
      discCenter,
      platterR,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = hairline
        ..color = isDarkSurface
            ? Colors.white.withValues(alpha: 0.18)
            : Colors.black.withValues(alpha: 0.08),
    );
  }

  void _drawRotatingVinylSubstrate(Canvas canvas, Rect discRect) {
    switch (style) {
      case VinylDiscStyle.classicBlack:
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = const RadialGradient(
              colors: [
                Color(0xFF15171E),
                Color(0xFF0A0B0F),
                Color(0xFF12141B),
                Color(0xFF07080B),
              ],
              stops: [0.0, 0.42, 0.78, 1.0],
            ).createShader(discRect),
        );

      case VinylDiscStyle.amberGold:
        // Rich backlit translucent cognac-amber & 24K champagne gold pressing.
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = const RadialGradient(
              colors: [
                Color(0xFF422005),
                Color(0xFF8F4A0E),
                Color(0xFFE09220),
                Color(0xFFC47015),
                Color(0xFF3E1C04),
              ],
              stops: [0.0, 0.40, 0.70, 0.89, 1.0],
            ).createShader(discRect),
        );
        // Organic smoky honey marbling clouds inside translucent amber.
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = SweepGradient(
              colors: [
                const Color(0xFFFFEA9E).withValues(alpha: 0.28),
                const Color(0xFF3A1802).withValues(alpha: 0.36),
                const Color(0xFFF7BE44).withValues(alpha: 0.24),
                const Color(0xFF4F2204).withValues(alpha: 0.32),
                const Color(0xFFFFDE7A).withValues(alpha: 0.22),
                const Color(0xFFFFEA9E).withValues(alpha: 0.28),
              ],
            ).createShader(discRect),
        );

      case VinylDiscStyle.liquidGlass:
        // Translucent smoked/frosted crystal quartz disc with prism dispersion.
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = RadialGradient(
              colors: isDarkSurface
                  ? const [
                      Color(0xCC262C42),
                      Color(0xB81B2134),
                      Color(0xCC2C3554),
                      Color(0xE63D4870),
                    ]
                  : const [
                      Color(0xECF7F9FE),
                      Color(0xE0E5EDF9),
                      Color(0xECF0F4FD),
                      Color(0xF5D6E2F6),
                    ],
              stops: const [0.0, 0.50, 0.84, 1.0],
            ).createShader(discRect),
        );
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = SweepGradient(
              colors: [
                const Color(0xFF38BDF8).withValues(alpha: 0.18),
                const Color(0xFF818CF8).withValues(alpha: 0.14),
                const Color(0xFFF472B6).withValues(alpha: 0.15),
                const Color(0xFFFBBF24).withValues(alpha: 0.11),
                const Color(0xFF38BDF8).withValues(alpha: 0.18),
              ],
            ).createShader(discRect),
        );

      case VinylDiscStyle.emeraldSmoke:
        // Deep translucent British-emerald / smoked jade audiophile pressing.
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = const RadialGradient(
              colors: [
                Color(0xFF0A241B),
                Color(0xFF0F4C3A),
                Color(0xFF16795A),
                Color(0xFF0D4433),
                Color(0xFF061A13),
              ],
              stops: [0.0, 0.42, 0.72, 0.90, 1.0],
            ).createShader(discRect),
        );
        // Smoky obsidian-jade swirl veins.
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = SweepGradient(
              colors: [
                const Color(0xFF6EE7B7).withValues(alpha: 0.24),
                const Color(0xFF04140E).withValues(alpha: 0.46),
                const Color(0xFF34D399).withValues(alpha: 0.22),
                const Color(0xFF062018).withValues(alpha: 0.42),
                const Color(0xFFA7F3D0).withValues(alpha: 0.18),
                const Color(0xFF6EE7B7).withValues(alpha: 0.24),
              ],
            ).createShader(discRect),
        );

      case VinylDiscStyle.rosePearl:
        // Collector's marbled sakura-rose, velvet plum & pearl-blush nebula swirl.
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = const RadialGradient(
              colors: [
                Color(0xFF561D3E),
                Color(0xFFBD4B7B),
                Color(0xFFF3B3CC),
                Color(0xFF913260),
                Color(0xFF361127),
              ],
              stops: [0.0, 0.38, 0.68, 0.88, 1.0],
            ).createShader(discRect),
        );
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = SweepGradient(
              colors: [
                const Color(0xFFFFE5EF).withValues(alpha: 0.46),
                const Color(0xFF5E173E).withValues(alpha: 0.46),
                const Color(0xFFF9A8D4).withValues(alpha: 0.36),
                const Color(0xFFC084FC).withValues(alpha: 0.32),
                const Color(0xFF471130).withValues(alpha: 0.44),
                const Color(0xFFFFE5EF).withValues(alpha: 0.46),
              ],
            ).createShader(discRect),
        );
        for (var k = 0; k < 5; k++) {
          final a = k * (math.pi * 2 / 5) + 0.3;
          final wispCenter = discCenter +
              Offset(math.cos(a) * radius * 0.42, math.sin(a) * radius * 0.42);
          final wispR = radius * 0.46;
          canvas.drawCircle(
            wispCenter,
            wispR,
            Paint()
              ..isAntiAlias = true
              ..shader = RadialGradient(
                colors: [
                  (k.isEven ? const Color(0xFFFFF1F5) : const Color(0xFFD8B4FE))
                      .withValues(alpha: 0.24),
                  Colors.transparent,
                ],
              ).createShader(
                  Rect.fromCircle(center: wispCenter, radius: wispR)),
          );
        }

      case VinylDiscStyle.holographic:
        // Deep midnight titanium lacquer + dynamic dual spectral diffraction.
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = const RadialGradient(
              colors: [
                Color(0xFF13172B),
                Color(0xFF0C1020),
                Color(0xFF171D36),
                Color(0xFF080A14),
              ],
              stops: [0.0, 0.46, 0.80, 1.0],
            ).createShader(discRect),
        );
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = SweepGradient(
              colors: [
                const Color(0xFF38BDF8).withValues(alpha: 0.50),
                const Color(0xFF818CF8).withValues(alpha: 0.42),
                const Color(0xFFF472B6).withValues(alpha: 0.48),
                const Color(0xFFFB923C).withValues(alpha: 0.40),
                const Color(0xFF34D399).withValues(alpha: 0.44),
                const Color(0xFF38BDF8).withValues(alpha: 0.50),
                const Color(0xFFA855F7).withValues(alpha: 0.46),
                const Color(0xFFEC4899).withValues(alpha: 0.44),
                const Color(0xFFFACC15).withValues(alpha: 0.36),
                const Color(0xFF38BDF8).withValues(alpha: 0.50),
              ],
            ).createShader(discRect),
        );
        canvas.drawCircle(
          discCenter,
          radius,
          Paint()
            ..isAntiAlias = true
            ..shader = RadialGradient(
              colors: [
                const Color(0xFF0A0D18).withValues(alpha: 0.74),
                const Color(0xFF0A0D18).withValues(alpha: 0.14),
                const Color(0xFF0A0D18).withValues(alpha: 0.36),
              ],
              stops: const [0.36, 0.68, 1.0],
            ).createShader(discRect),
        );
    }
  }

  /// Renders ALL concentric LP micro-grooves, 4 song track bands, track-gap
  /// silence rings, and dead-wax luster in a SINGLE analytical GPU
  /// [RadialGradient] shader pass -> 256-level per-pixel anti-aliasing with
  /// ZERO polygon tessellation and ZERO 4× MSAA ring stair-stepping!
  void _drawAnalyticalMicroGrooves(Canvas canvas, Rect discRect) {
    final isLightDisc = style == VinylDiscStyle.liquidGlass && !isDarkSurface;
    final hiCol = isLightDisc ? const Color(0xFF475569) : Colors.white;
    const loCol = Colors.black;

    final hiMax = switch (style) {
      VinylDiscStyle.classicBlack => 0.115,
      VinylDiscStyle.liquidGlass => isLightDisc ? 0.12 : 0.15,
      VinylDiscStyle.amberGold => 0.14,
      VinylDiscStyle.emeraldSmoke => 0.14,
      VinylDiscStyle.rosePearl => 0.15,
      VinylDiscStyle.holographic => 0.19,
    };
    final loMax = switch (style) {
      VinylDiscStyle.classicBlack => 0.34,
      VinylDiscStyle.liquidGlass => isLightDisc ? 0.05 : 0.18,
      VinylDiscStyle.amberGold => 0.25,
      VinylDiscStyle.emeraldSmoke => 0.26,
      VinylDiscStyle.rosePearl => 0.20,
      VinylDiscStyle.holographic => 0.28,
    };

    const trackGaps = [0.54, 0.685, 0.825];
    final stops = <double>[0.0, 0.355];
    final colors = <Color>[Colors.transparent, Colors.transparent];

    stops.addAll([0.396, 0.402, 0.408]);
    colors.addAll([
      Colors.transparent,
      hiCol.withValues(alpha: hiMax * 1.15),
      Colors.transparent,
    ]);

    final ringCount = radius >= 60 ? 52 : 28;
    const startF = 0.416;
    const endF = 0.946;
    for (var i = 0; i < ringCount; i++) {
      final f = startF + (i / (ringCount - 1)) * (endF - startF);
      var nearGap = false;
      for (final g in trackGaps) {
        if ((f - g).abs() < 0.012) {
          nearGap = true;
          break;
        }
      }
      stops.add(f);
      if (nearGap) {
        colors.add(hiCol.withValues(alpha: hiMax * 0.90));
      } else {
        final bandBoost = (f > 0.55 && f < 0.68) || f > 0.83 ? 0.72 : 1.0;
        final wave = 0.60 + 0.40 * math.sin(i * 1.7 + 0.4);
        if (i.isEven) {
          colors.add(hiCol.withValues(alpha: hiMax * wave * bandBoost));
        } else {
          colors.add(loCol.withValues(alpha: loMax * wave * bandBoost));
        }
      }
    }

    stops.addAll([0.960, 1.0]);
    colors.addAll([Colors.transparent, Colors.transparent]);

    canvas.drawCircle(
      discCenter,
      radius - 0.5,
      Paint()
        ..isAntiAlias = true
        ..shader = RadialGradient(
          stops: stops,
          colors: colors,
        ).createShader(discRect),
    );
  }

  void _drawAnisotropicStudioSheen(Canvas canvas, Rect discRect) {
    final shimmer = math.sin(angle * 2.0) * 0.016;
    final keyAlpha = switch (style) {
      VinylDiscStyle.classicBlack => 0.28,
      VinylDiscStyle.liquidGlass => isDarkSurface ? 0.30 : 0.48,
      VinylDiscStyle.amberGold => 0.30,
      VinylDiscStyle.emeraldSmoke => 0.28,
      VinylDiscStyle.rosePearl => 0.27,
      VinylDiscStyle.holographic => 0.32,
    };
    final coneTint = style == VinylDiscStyle.amberGold
        ? const Color(0xFFFFF4D2)
        : style == VinylDiscStyle.emeraldSmoke
            ? const Color(0xFFECFDF5)
            : Colors.white;

    // 1. Broad soft studio softbox hourglass reflection.
    canvas.drawCircle(
      discCenter,
      radius * 0.96,
      Paint()
        ..isAntiAlias = true
        ..shader = SweepGradient(
          transform: GradientRotation(-0.78 + shimmer),
          stops: const [
            0.00,
            0.05,
            0.13,
            0.22,
            0.38,
            0.50,
            0.55,
            0.63,
            0.72,
            0.88,
            1.00,
          ],
          colors: [
            coneTint.withValues(alpha: keyAlpha),
            coneTint.withValues(alpha: keyAlpha * 0.55),
            coneTint.withValues(alpha: keyAlpha * 0.12),
            Colors.transparent,
            coneTint.withValues(alpha: keyAlpha * 0.08),
            coneTint.withValues(alpha: keyAlpha * 0.92),
            coneTint.withValues(alpha: keyAlpha * 0.48),
            coneTint.withValues(alpha: keyAlpha * 0.10),
            Colors.transparent,
            coneTint.withValues(alpha: keyAlpha * 0.08),
            coneTint.withValues(alpha: keyAlpha),
          ],
        ).createShader(discRect),
    );

    // 2. Crisp narrow specular highlight core inside the studio cone.
    canvas.drawCircle(
      discCenter,
      radius * 0.94,
      Paint()
        ..isAntiAlias = true
        ..shader = SweepGradient(
          transform: GradientRotation(-0.78 + shimmer * 1.4),
          stops: const [0.00, 0.025, 0.06, 0.46, 0.50, 0.525, 0.56, 0.96, 1.00],
          colors: [
            Colors.white.withValues(alpha: keyAlpha * 0.52),
            Colors.white.withValues(alpha: keyAlpha * 0.14),
            Colors.transparent,
            Colors.transparent,
            Colors.white.withValues(alpha: keyAlpha * 0.42),
            Colors.white.withValues(alpha: keyAlpha * 0.12),
            Colors.transparent,
            Colors.transparent,
            Colors.white.withValues(alpha: keyAlpha * 0.52),
          ],
        ).createShader(discRect),
    );
  }

  void _drawActiveGrooveGlint(Canvas canvas, double hairline) {
    // Whisper-subtle illuminated groove ring right where the stylus sits!
    final activeR = radius * (0.86 - trackProgress.clamp(0.0, 1.0) * 0.405);
    canvas.drawArc(
      Rect.fromCircle(center: discCenter, radius: activeR),
      0.38,
      0.62,
      false,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, hairline * 2.0)
        ..strokeCap = StrokeCap.round
        ..color = accent.withValues(alpha: 0.34 * stylusDropped),
    );
  }

  /// Analytical 256-level smooth outer vinyl bevel & Fresnel glass rim.
  void _drawOuterBevel(Canvas canvas, Rect discRect) {
    final isPrismRim = style == VinylDiscStyle.liquidGlass ||
        style == VinylDiscStyle.holographic;
    final pxFrac = (1.5 / math.max(10.0, radius)).clamp(0.008, 0.04);

    if (isPrismRim) {
      canvas.drawCircle(
        discCenter,
        radius,
        Paint()
          ..isAntiAlias = true
          ..shader = RadialGradient(
            stops: [
              0.0,
              (1.0 - pxFrac * 2.4).clamp(0.0, 0.96),
              (1.0 - pxFrac * 1.1).clamp(0.0, 0.985),
              1.0,
            ],
            colors: [
              Colors.transparent,
              Colors.transparent,
              Colors.white.withValues(alpha: 0.42),
              Colors.transparent,
            ],
          ).createShader(discRect),
      );
      canvas.drawCircle(
        discCenter,
        radius - 0.8,
        Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..shader = SweepGradient(
            colors: [
              const Color(0xFF38BDF8).withValues(alpha: 0.68),
              const Color(0xFF818CF8).withValues(alpha: 0.52),
              const Color(0xFFF472B6).withValues(alpha: 0.68),
              const Color(0xFFFBBF24).withValues(alpha: 0.56),
              const Color(0xFF38BDF8).withValues(alpha: 0.68),
            ],
          ).createShader(discRect),
      );
    } else {
      canvas.drawCircle(
        discCenter,
        radius,
        Paint()
          ..isAntiAlias = true
          ..shader = RadialGradient(
            stops: [
              0.0,
              (1.0 - pxFrac * 2.5).clamp(0.0, 0.95),
              (1.0 - pxFrac * 1.2).clamp(0.0, 0.98),
              (1.0 - pxFrac * 0.3).clamp(0.0, 0.995),
              1.0,
            ],
            colors: [
              Colors.transparent,
              Colors.transparent,
              Colors.white.withValues(alpha: 0.20),
              Colors.black.withValues(alpha: 0.42),
              Colors.transparent,
            ],
          ).createShader(discRect),
      );
    }
  }

  void _drawCenterLabel(Canvas canvas) {
    final labelR = radius * 0.342;
    final labelRect = Rect.fromCircle(center: discCenter, radius: labelR);
    final edgePx = (1.1 / math.max(10.0, labelR)).clamp(0.012, 0.045);

    // Smooth analytical drop shadow onto the dead-wax ring (256-level AA!).
    final shadowR = labelR + 2.2;
    canvas.drawCircle(
      discCenter,
      shadowR,
      Paint()
        ..isAntiAlias = true
        ..shader = RadialGradient(
          stops: const [0.88, 0.96, 1.0],
          colors: [
            Colors.black.withValues(alpha: 0.42),
            Colors.black.withValues(alpha: 0.16),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: discCenter, radius: shadowR)),
    );

    final (Color c1, Color c2, Color foil, Color textCol) = switch (style) {
      VinylDiscStyle.classicBlack => (
          const Color(0xFFD92D46),
          const Color(0xFF8B1328),
          const Color(0xFFF7D794),
          const Color(0xFFFFF6EB),
        ),
      VinylDiscStyle.amberGold => (
          const Color(0xFF211C18),
          const Color(0xFF0E0B09),
          const Color(0xFFF5C451),
          const Color(0xFFFFF3C4),
        ),
      VinylDiscStyle.liquidGlass => (
          const Color(0xFFFAFBFD),
          const Color(0xFFDCE5F8),
          const Color(0xFF6366F1),
          const Color(0xFF1E293B),
        ),
      VinylDiscStyle.emeraldSmoke => (
          const Color(0xFFFDF8EE),
          const Color(0xFFE7DEC9),
          const Color(0xFF0F7657),
          const Color(0xFF0D2E23),
        ),
      VinylDiscStyle.rosePearl => (
          const Color(0xFFFFF4F8),
          const Color(0xFFF5D0E0),
          const Color(0xFFBE185D),
          const Color(0xFF500724),
        ),
      VinylDiscStyle.holographic => (
          const Color(0xFF161B32),
          const Color(0xFF0A0D1A),
          const Color(0xFF38BDF8),
          const Color(0xFFE0F2FE),
        ),
    };

    canvas.drawCircle(
      discCenter,
      labelR,
      Paint()
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c1, c2],
        ).createShader(labelRect),
    );

    // Analytical 256-level smooth foil trim rings + outer paper edge feather
    // (completely replaces jagged stroked gold circles!).
    canvas.drawCircle(
      discCenter,
      labelR,
      Paint()
        ..isAntiAlias = true
        ..shader = RadialGradient(
          stops: [
            0.0,
            0.31,
            0.34,
            0.37,
            0.865,
            0.895,
            0.925,
            (1.0 - edgePx * 1.4).clamp(0.93, 0.985),
            1.0,
          ],
          colors: [
            Colors.transparent,
            Colors.transparent,
            foil.withValues(alpha: 0.42),
            Colors.transparent,
            Colors.transparent,
            foil.withValues(alpha: 0.80),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withValues(alpha: 0.28),
          ],
        ).createShader(labelRect),
    );

    // Top studio emblem: 3 crisp mini soundwave bars.
    final markPaint = Paint()
      ..isAntiAlias = true
      ..color = textCol.withValues(alpha: 0.85)
      ..strokeWidth = math.max(1.25, radius * 0.013)
      ..strokeCap = StrokeCap.round;

    final emblemY = discCenter.dy - labelR * 0.56;
    final barHalf = labelR * 0.105;
    canvas.drawLine(
      Offset(discCenter.dx - labelR * 0.13, emblemY - barHalf * 0.65),
      Offset(discCenter.dx - labelR * 0.13, emblemY + barHalf * 0.65),
      markPaint,
    );
    canvas.drawLine(
      Offset(discCenter.dx, emblemY - barHalf * 1.15),
      Offset(discCenter.dx, emblemY + barHalf * 1.15),
      markPaint,
    );
    canvas.drawLine(
      Offset(discCenter.dx + labelR * 0.13, emblemY - barHalf * 0.65),
      Offset(discCenter.dx + labelR * 0.13, emblemY + barHalf * 0.65),
      markPaint,
    );

    if (radius >= 52) {
      final title = (labelTitle ?? 'STEREO LP').toUpperCase();
      final subtitle = (labelSubtitle ?? '33⅓ RPM').toUpperCase();
      _drawLabelText(
        canvas,
        title.length > 12 ? title.substring(0, 12) : title,
        Offset(discCenter.dx, discCenter.dy + labelR * 0.45),
        fontSize: (radius * 0.068).clamp(5.8, 8.5),
        color: textCol.withValues(alpha: 0.94),
        weight: FontWeight.w700,
        maxWidth: labelR * 1.45,
      );
      _drawLabelText(
        canvas,
        subtitle.length > 12 ? subtitle.substring(0, 12) : subtitle,
        Offset(discCenter.dx, discCenter.dy + labelR * 0.66),
        fontSize: (radius * 0.052).clamp(4.8, 6.6),
        color: foil.withValues(alpha: 0.96),
        weight: FontWeight.w600,
        maxWidth: labelR * 1.20,
      );
    }
  }

  void _drawStationaryLabelLighting(Canvas canvas) {
    final labelR = radius * 0.342;
    final labelRect = Rect.fromCircle(center: discCenter, radius: labelR);

    canvas.drawCircle(
      discCenter,
      labelR,
      Paint()
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.14),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.16),
          ],
        ).createShader(labelRect),
    );

    // Analytical 256-level embossed LP pressing-die ring (ZERO stroked stair-steps!).
    canvas.drawCircle(
      discCenter,
      labelR,
      Paint()
        ..isAntiAlias = true
        ..shader = RadialGradient(
          stops: const [0.40, 0.435, 0.455, 0.48],
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.22),
            Colors.white.withValues(alpha: 0.16),
            Colors.transparent,
          ],
        ).createShader(labelRect),
    );
  }

  void _drawLabelText(
    Canvas canvas,
    String text,
    Offset center, {
    required double fontSize,
    required Color color,
    required FontWeight weight,
    required double maxWidth,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: weight,
          letterSpacing: 0.9,
          color: color,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: maxWidth);
    tp
      ..paint(
        canvas,
        Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
      )
      ..dispose();
  }

  @override
  bool shouldRepaint(covariant _VinylPlatterPainter oldDelegate) {
    return oldDelegate.live != live ||
        oldDelegate.style != style ||
        oldDelegate.accent != accent ||
        oldDelegate.radius != radius ||
        oldDelegate.isDarkSurface != isDarkSurface ||
        oldDelegate.hasCustomArtwork != hasCustomArtwork ||
        oldDelegate.labelTitle != labelTitle ||
        oldDelegate.labelSubtitle != labelSubtitle;
  }
}

class _SpindleOverlayPainter extends CustomPainter {
  const _SpindleOverlayPainter({
    required this.discCenter,
    required this.radius,
    required this.style,
  });

  final Offset discCenter;
  final double radius;
  final VinylDiscStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    _drawMachinedSpindle(canvas, discCenter, radius, style);
  }

  @override
  bool shouldRepaint(covariant _SpindleOverlayPainter oldDelegate) {
    return oldDelegate.discCenter != discCenter ||
        oldDelegate.radius != radius ||
        oldDelegate.style != style;
  }
}

void _drawMachinedSpindle(
  Canvas canvas,
  Offset center,
  double radius,
  VinylDiscStyle style,
) {
  final collarR = math.max(4.2, radius * 0.068);
  final pinR = math.max(2.3, radius * 0.036);
  final isBrass =
      style == VinylDiscStyle.amberGold || style == VinylDiscStyle.emeraldSmoke;

  canvas.drawCircle(
    center,
    collarR + 1.1,
    Paint()
      ..isAntiAlias = true
      ..color = Colors.black.withValues(alpha: 0.46),
  );

  canvas.drawCircle(
    center,
    collarR,
    Paint()
      ..isAntiAlias = true
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isBrass
            ? const [Color(0xFFFFF0B8), Color(0xFFB7791F), Color(0xFF5A3709)]
            : const [Color(0xFFFFFFFF), Color(0xFF94A3B8), Color(0xFF334155)],
      ).createShader(Rect.fromCircle(center: center, radius: collarR)),
  );

  canvas.drawCircle(
    center,
    pinR * 1.2,
    Paint()
      ..isAntiAlias = true
      ..color = const Color(0xFF0A0B0F),
  );

  canvas.drawCircle(
    center,
    pinR,
    Paint()
      ..isAntiAlias = true
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.35),
        colors: isBrass
            ? const [Color(0xFFFFFBEB), Color(0xFFD99A2E), Color(0xFF6B420D)]
            : const [Color(0xFFFFFFFF), Color(0xFFCBD5E1), Color(0xFF475569)],
      ).createShader(Rect.fromCircle(center: center, radius: pinR)),
  );
}

/// Precision Technics SL-1200G / Bang & Olufsen-inspired articulated S-tonearm
/// with physical armrest cradle, machined 3D gimbal (4 hex screws + anti-skate
/// dial + calibrated counterweight), 2-stage cueing shadow height, and exact
/// groove-tracking trigonometry (`0.86 R` outer groove -> `0.45 R` inner groove).
class _TonearmPainter extends CustomPainter {
  const _TonearmPainter({
    required this.discCenter,
    required this.discRadius,
    required this.live,
    required this.style,
    required this.accent,
    required this.isDarkSurface,
    required this.dpr,
    super.repaint,
  });

  final Offset discCenter;
  final double discRadius;
  final _VinylLiveState live;
  final VinylDiscStyle style;
  final Color accent;
  final bool isDarkSurface;
  final double dpr;

  double get swing => live.armSwing;
  double get drop => live.armDrop;
  double get progress => live.armProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final safeDpr = dpr > 0 ? dpr : 1.0;
    final hairline = 1.0 / safeDpr;

    final pivot = Offset(
      discCenter.dx + discRadius * 1.10,
      discCenter.dy - discRadius * 0.76,
    );
    final baseR = discRadius * 0.175;

    // Mathematically exact groove tracking:
    //   restAngle (-0.06 rad) -> cleanly outside platter rim (1.18 R), inside armrest clip.
    //   outerGroove (+0.22 rad) -> outer Track 1 lead-in groove (0.86 R).
    //   innerGroove (+0.53 rad) -> inner Track 4 run-out groove (0.45 R).
    const restAngle = -0.06;
    final trackAngle = 0.22 + progress.clamp(0.0, 1.0) * 0.31;
    final smoothSwing = Curves.easeInOutCubic.transform(swing.clamp(0.0, 1.0));
    final smoothDrop = Curves.easeOutCubic.transform(drop.clamp(0.0, 1.0));
    final armAngle = restAngle + (trackAngle - restAngle) * smoothSwing;

    final isBrassHardware = style == VinylDiscStyle.amberGold ||
        style == VinylDiscStyle.emeraldSmoke;
    final isRoseHardware = style == VinylDiscStyle.rosePearl;

    final metalLight = isBrassHardware
        ? const Color(0xFFFFF1C2)
        : isRoseHardware
            ? const Color(0xFFFFE4EF)
            : const Color(0xFFF8FAFC);
    final metalMid = isBrassHardware
        ? const Color(0xFFCFA043)
        : isRoseHardware
            ? const Color(0xFFD698B2)
            : (isDarkSurface
                ? const Color(0xFF94A3B8)
                : const Color(0xFF64748B));
    final metalDark = isBrassHardware
        ? const Color(0xFF53360B)
        : isRoseHardware
            ? const Color(0xFF55253B)
            : const Color(0xFF1E293B);

    // 1. Physical Tonearm Armrest Pillar & Cradle Clip mounted on the plinth.
    live.drawLayer(
      canvas,
      'tonearmBase',
      (style, isDarkSurface, discCenter, discRadius, hairline),
      (c) {
        _drawArmrestCradle(
          c,
          pivot: pivot,
          restAngle: restAngle,
          metalLight: metalLight,
          metalMid: metalMid,
          metalDark: metalDark,
          hairline: hairline,
        );

        // 2. Machined 3D Gimbal Base Housing (with anti-skate dial & 4 hex bolts).
        _drawGimbalBase(
          c,
          pivot: pivot,
          baseR: baseR,
          metalLight: metalLight,
          metalMid: metalMid,
          metalDark: metalDark,
          hairline: hairline,
        );
      },
    );

    // 3. Rotating S-Arm Assembly, Counterweight, Headshell & Stylus.
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(armAngle);

    final armLen = discRadius * 1.24;
    final bendY = armLen * 0.64;
    final bendCtrl = Offset(0, armLen * 0.80);
    final headEnd = Offset(-discRadius * 0.105, armLen);
    // Exact analytical tangent at the end of the J-arm Bezier (~22 deg, Technics standard)
    // so the headshell aligns seamlessly with zero kink at the collar joint.
    final tangentDelta = headEnd - bendCtrl;
    final headTangentAngle = math.atan2(-tangentDelta.dx, tangentDelta.dy);

    // Sample smooth J-arm centerline points for 256-level GPU vertex-alpha AA rendering.
    final armPoints = <Offset>[
      Offset(0, -baseR * 1.12),
      Offset(0, bendY),
    ];
    const bendSteps = 14;
    final p0 = Offset(0, bendY);
    for (var i = 1; i <= bendSteps; i++) {
      final t = i / bendSteps;
      final inv = 1.0 - t;
      armPoints.add(
        Offset(
          inv * inv * p0.dx + 2 * inv * t * bendCtrl.dx + t * t * headEnd.dx,
          inv * inv * p0.dy + 2 * inv * t * bendCtrl.dy + t * t * headEnd.dy,
        ),
      );
    }

    // Dynamic elevation shadow: tighter when stylus touches vinyl, softer when lifted.
    final liftHeight = 1.0 - smoothDrop * 0.55;
    final tubeW = math.max(3.2, discRadius * 0.044);
    final shadowAlpha =
        (isDarkSurface ? 0.38 : 0.15) * (0.75 + 0.25 * smoothDrop);
    canvas.save();
    canvas.translate(2.4 + 2.8 * liftHeight, 3.2 + 3.6 * liftHeight);
    drawAnalyticalCurve(
      canvas: canvas,
      points: armPoints,
      strokeWidth: tubeW * 1.12,
      dpr: safeDpr,
      aaPixels: 2.2,
      colorAt: (_) => Colors.black.withValues(alpha: shadowAlpha),
    );
    canvas.restore();

    // Calibrated rear counterweight barrel + black tracking-force ring.
    final cwCenter = Offset(0, -baseR * 0.94);
    final cwW = baseR * 0.78;
    final cwH = baseR * 0.90;
    final cwRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: cwCenter, width: cwW, height: cwH),
      Radius.circular(baseR * 0.16),
    );
    canvas.drawRRect(
      cwRect.shift(const Offset(1.5, 2.5)),
      Paint()
        ..isAntiAlias = true
        ..color = Colors.black.withValues(alpha: 0.30),
    );
    canvas.drawRRect(
      cwRect,
      Paint()
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [metalDark, metalLight, metalMid, metalDark],
          stops: const [0.0, 0.34, 0.68, 1.0],
        ).createShader(cwRect.outerRect),
    );
    // Calibration black ring on counterweight front.
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(0, cwCenter.dy + cwH * 0.26),
        width: cwW * 0.98,
        height: cwH * 0.18,
      ),
      Paint()
        ..isAntiAlias = true
        ..color = const Color(0xFF14161E),
    );

    // 256-level GPU vertex-alpha J-tonearm tube (eliminates diagonal MSAA stair-stepping).
    final armCaps = AnalyticalCircleBatch();
    drawAnalyticalCurve(
      canvas: canvas,
      points: armPoints,
      strokeWidth: tubeW,
      dpr: safeDpr,
      aaPixels: 1.15,
      colorAt: (t) =>
          Color.lerp(
              metalMid, metalLight, 0.45 + 0.25 * math.sin(t * math.pi)) ??
          metalMid,
      capBatch: armCaps,
    );
    // Specular metallic ridge along the tube centerline.
    drawAnalyticalCurve(
      canvas: canvas,
      points: armPoints,
      strokeWidth: math.max(1.0, tubeW * 0.30),
      dpr: safeDpr,
      aaPixels: 1.05,
      colorAt: (_) => Colors.white.withValues(alpha: 0.72),
    );
    // Metallic headshell locking collar nut (SDF circle).
    armCaps.addDisc(headEnd.dx, headEnd.dy, tubeW * 0.72, metalMid);
    armCaps.addRing(
      headEnd.dx,
      headEnd.dy,
      tubeW * 0.72,
      metalLight.withValues(alpha: 0.70),
      fine: true,
    );
    armCaps.draw(canvas);

    // 4. Tangent-Aligned Cartridge Headshell + Finger Lift + Stylus.
    canvas.save();
    canvas.translate(headEnd.dx, headEnd.dy);
    canvas.rotate(headTangentAngle);

    final headW = math.max(7.6, discRadius * 0.112);
    final headH = math.max(14.5, discRadius * 0.215);
    final headRRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset(0, headH * 0.36), width: headW, height: headH),
      Radius.circular(headW * 0.22),
    );

    // Elevated headshell shadow.
    canvas.drawRRect(
      headRRect.shift(Offset(1.8 + 1.8 * liftHeight, 2.5 + 2.5 * liftHeight)),
      Paint()
        ..isAntiAlias = true
        ..color = Colors.black.withValues(alpha: 0.34),
    );

    // Anodized matte-obsidian cartridge shell with clean bevel.
    final outerBevel = headRRect.inflate(0.8);
    canvas.drawRRect(
      outerBevel,
      Paint()
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            metalLight.withValues(alpha: 0.55),
            metalDark.withValues(alpha: 0.65),
          ],
        ).createShader(outerBevel.outerRect),
    );
    canvas.drawRRect(
      headRRect,
      Paint()
        ..isAntiAlias = true
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF333847), Color(0xFF141720), Color(0xFF0A0C11)],
        ).createShader(headRRect.outerRect),
    );

    // Curved metallic finger-lift cueing hook on outer-right edge of headshell
    // (classic downward-swept arc with 3D drop shadow, metallic shading,
    // specular ridge, and 256-level GPU vertex-alpha AA).
    final liftP0 = Offset(headW * 0.46, headH * 0.16);
    final liftCtrl = Offset(headW * 0.98, headH * 0.24);
    final liftP2 = Offset(headW * 1.14, headH * 0.44);
    final liftPoints = <Offset>[];
    const liftSteps = 12;
    for (var i = 0; i <= liftSteps; i++) {
      final t = i / liftSteps;
      final inv = 1.0 - t;
      liftPoints.add(
        Offset(
          inv * inv * liftP0.dx + 2 * inv * t * liftCtrl.dx + t * t * liftP2.dx,
          inv * inv * liftP0.dy + 2 * inv * t * liftCtrl.dy + t * t * liftP2.dy,
        ),
      );
    }
    final liftBaseW = math.max(1.45, tubeW * 0.44);

    // 1) Elevated drop shadow beneath the hook.
    canvas.save();
    canvas.translate(1.2 + 0.9 * liftHeight, 1.8 + 1.2 * liftHeight);
    drawAnalyticalCurve(
      canvas: canvas,
      points: liftPoints,
      strokeWidth: liftBaseW * 1.08,
      dpr: safeDpr,
      aaPixels: 1.8,
      colorAt: (_) => Colors.black.withValues(alpha: 0.36),
    );
    canvas.restore();

    final headBatch = AnalyticalCircleBatch();
    // 2) Dark metallic underside contour for cylindrical depth.
    drawAnalyticalCurve(
      canvas: canvas,
      points: liftPoints,
      strokeWidth: liftBaseW,
      dpr: safeDpr,
      aaPixels: 1.1,
      colorAt: (t) =>
          Color.lerp(metalDark, metalMid, 0.45 + 0.35 * t) ?? metalMid,
      capBatch: headBatch,
    );
    // 3) Brushed metallic core shifted slightly toward the light source.
    canvas.save();
    canvas.translate(-0.22, -0.22);
    drawAnalyticalCurve(
      canvas: canvas,
      points: liftPoints,
      strokeWidth: liftBaseW * 0.68,
      dpr: safeDpr,
      aaPixels: 1.05,
      colorAt: (t) =>
          Color.lerp(metalMid, metalLight, 0.55 + 0.45 * t) ?? metalLight,
    );
    // 4) Crisp specular highlight ridge along the upper curve.
    drawAnalyticalCurve(
      canvas: canvas,
      points: liftPoints,
      strokeWidth: math.max(0.55, liftBaseW * 0.28),
      dpr: safeDpr,
      aaPixels: 1.0,
      colorAt: (t) =>
          Colors.white.withValues(alpha: 0.55 + 0.35 * math.sin(t * math.pi)),
    );
    canvas.restore();

    // Mounting lug where hook joins the headshell & polished tip bead (SDF).
    headBatch.addDisc(liftP0.dx, liftP0.dy, liftBaseW * 0.62, metalMid);
    headBatch.addDisc(liftP2.dx, liftP2.dy, liftBaseW * 0.56, metalLight);

    // Two silver cartridge mounting screws (256-level SDF circles).
    final screwY = headH * 0.28;
    final screwColor = metalLight.withValues(alpha: 0.90);
    final screwR = math.max(0.95, headW * 0.09);
    headBatch.addDisc(-headW * 0.22, screwY, screwR, screwColor);
    headBatch.addDisc(headW * 0.22, screwY, screwR, screwColor);

    // Precision stylus tip & warm tracking glow when needle touches the vinyl.
    final tipPos = Offset(0, headH * 0.74);
    if (smoothDrop > 0.10) {
      canvas.drawCircle(
        tipPos,
        headW * 0.56,
        Paint()
          ..isAntiAlias = true
          ..shader = RadialGradient(
            colors: [
              accent.withValues(alpha: 0.62 * smoothDrop),
              accent.withValues(alpha: 0.18 * smoothDrop),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: tipPos, radius: headW * 0.56)),
      );
    }
    headBatch.addDisc(
      tipPos.dx,
      tipPos.dy,
      math.max(1.4, headW * 0.15),
      Color.lerp(
            metalLight.withValues(alpha: 0.65),
            accent,
            smoothDrop,
          ) ??
          accent,
    );
    headBatch.draw(canvas);

    canvas.restore(); // End headshell transform.

    // 5. Top 3D Y-Yoke Gimbal Bridge & Bearing Cap over pivot.
    final yokeRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: Offset.zero, width: baseR * 0.92, height: baseR * 0.56),
      Radius.circular(baseR * 0.24),
    );
    canvas.drawRRect(
      yokeRect,
      Paint()
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [metalLight, metalMid, metalDark],
        ).createShader(yokeRect.outerRect),
    );
    canvas.drawCircle(
      Offset.zero,
      baseR * 0.34,
      Paint()
        ..isAntiAlias = true
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [metalLight, metalMid, metalDark],
        ).createShader(
            Rect.fromCircle(center: Offset.zero, radius: baseR * 0.34)),
    );

    canvas.restore(); // End tonearm rotation.
  }

  void _drawArmrestCradle(
    Canvas canvas, {
    required Offset pivot,
    required double restAngle,
    required Color metalLight,
    required Color metalMid,
    required Color metalDark,
    required double hairline,
  }) {
    // Position the armrest pillar directly under the parked tonearm tube (at 56% armLen).
    final restDist = discRadius * 0.68;
    final restPos = pivot +
        Offset(
          -math.sin(restAngle) * restDist,
          math.cos(restAngle) * restDist,
        );
    final pillarR = math.max(3.6, discRadius * 0.048);

    // Pillar shadow.
    canvas.drawCircle(
      restPos + const Offset(1.5, 2.0),
      pillarR * 1.25,
      Paint()
        ..isAntiAlias = true
        ..color = Colors.black.withValues(alpha: isDarkSurface ? 0.42 : 0.14),
    );
    // Anodized deck post.
    canvas.drawCircle(
      restPos,
      pillarR,
      Paint()
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [metalMid, metalDark],
        ).createShader(Rect.fromCircle(center: restPos, radius: pillarR)),
    );
    // U-shaped cradle clip lips embracing the tonearm tube when parked.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: restPos, width: pillarR * 2.2, height: pillarR * 0.9),
        Radius.circular(pillarR * 0.35),
      ),
      Paint()
        ..isAntiAlias = true
        ..color =
            isDarkSurface ? const Color(0xFF1F2330) : const Color(0xFF334155),
    );
    canvas.drawCircle(
      restPos,
      pillarR,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = hairline
        ..color = metalLight.withValues(alpha: 0.35),
    );
  }

  void _drawGimbalBase(
    Canvas canvas, {
    required Offset pivot,
    required double baseR,
    required Color metalLight,
    required Color metalMid,
    required Color metalDark,
    required double hairline,
  }) {
    // Grounded gimbal pedestal shadow.
    canvas.drawCircle(
      pivot + const Offset(0, 3.0),
      baseR * 1.14,
      Paint()
        ..isAntiAlias = true
        ..shader = RadialGradient(
          colors: [
            Colors.black.withValues(alpha: isDarkSurface ? 0.52 : 0.20),
            Colors.transparent,
          ],
          stops: const [0.64, 1.0],
        ).createShader(
          Rect.fromCircle(
              center: pivot + const Offset(0, 3.0), radius: baseR * 1.14),
        ),
    );

    // Side anti-skate calibration dial at ~4:30 o'clock on the gimbal base.
    final dialPos = pivot + Offset(baseR * 0.84, baseR * 0.52);
    final dialR = baseR * 0.28;
    canvas.drawCircle(
      dialPos,
      dialR,
      Paint()
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [metalLight, metalMid, metalDark],
        ).createShader(Rect.fromCircle(center: dialPos, radius: dialR)),
    );
    canvas.drawCircle(
      dialPos,
      dialR * 0.55,
      Paint()
        ..isAntiAlias = true
        ..color = const Color(0xFF14161E),
    );

    // Outer machined aluminum gimbal mounting flange.
    final baseRect = Rect.fromCircle(center: pivot, radius: baseR);
    canvas.drawCircle(
      pivot,
      baseR,
      Paint()
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [metalLight, metalMid, metalDark],
        ).createShader(baseRect),
    );

    // Recessed inner VTA bearing ring.
    canvas.drawCircle(
      pivot,
      baseR * 0.74,
      Paint()
        ..isAntiAlias = true
        ..color =
            isDarkSurface ? const Color(0xFF151721) : const Color(0xFF232733),
    );
    canvas.drawCircle(
      pivot,
      baseR * 0.74,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = hairline * 1.2
        ..color = metalLight.withValues(alpha: 0.45),
    );

    // 4 precision micro-machined hex mounting screws at 45° diagonals.
    final boltPaint = Paint()
      ..isAntiAlias = true
      ..color = metalDark.withValues(alpha: 0.78);
    final boltR = math.max(1.0, baseR * 0.065);
    final boltOrbit = baseR * 0.87;
    for (var k = 0; k < 4; k++) {
      final a = math.pi / 4 + k * math.pi / 2;
      canvas.drawCircle(
        pivot + Offset(math.cos(a) * boltOrbit, math.sin(a) * boltOrbit),
        boltR,
        boltPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TonearmPainter oldDelegate) {
    return oldDelegate.live != live ||
        oldDelegate.style != style ||
        oldDelegate.accent != accent ||
        oldDelegate.isDarkSurface != isDarkSurface ||
        oldDelegate.discRadius != discRadius;
  }
}
