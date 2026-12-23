// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Animated concentric glow ring effect rendered behind a button (such as
/// `WavePlayButton`) while audio is playing.
///
/// Uses an immutable [CustomPainter] driven directly by the [AnimationController]
/// `repaint` listenable — avoiding widget rebuilds and ensuring zero mutations
/// during `build()`.
class WaveButtonGlow extends StatefulWidget {
  /// Creates a [WaveButtonGlow].
  const WaveButtonGlow({
    super.key,
    required this.child,
    this.glowCount = 2,
    this.glowColor = const Color(0xFF007AFF),
    this.glowShape = BoxShape.circle,
    this.glowBorderRadius,
    this.duration = const Duration(milliseconds: 1000),
    this.animate = true,
    this.repeat = true,
    this.curve = Curves.fastOutSlowIn,
    this.glowRadiusFactor = 0.25,
  }) : assert(glowCount >= 0, 'glowCount cannot be negative');

  /// Foreground widget rendered above the glow rings.
  final Widget child;

  /// Number of expanding concentric glow rings.
  final int glowCount;

  /// Color of the glow rings.
  final Color glowColor;

  /// Shape of the glow ring (circle or rectangle).
  final BoxShape glowShape;

  /// Optional corner radius when [glowShape] is [BoxShape.rectangle].
  final BorderRadius? glowBorderRadius;

  /// Duration of one full glow expansion cycle.
  final Duration duration;

  /// Whether the glow animation is active.
  final bool animate;

  /// Whether the glow animation repeats continuously while [animate] is `true`.
  final bool repeat;

  /// Easing curve applied to the expanding rings.
  final Curve curve;

  /// Expansion multiplier relative to the child's base radius.
  final double glowRadiusFactor;

  @override
  State<WaveButtonGlow> createState() => _WaveButtonGlowState();
}

class _WaveButtonGlowState extends State<WaveButtonGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
  }

  bool? _reduceMotion;

  bool get _animates => widget.animate && _reduceMotion == false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion == reduceMotion) return;
    final isFirstRun = _reduceMotion == null;
    _reduceMotion = reduceMotion;
    if (_animates) {
      _startAnimation();
    } else if (!isFirstRun) {
      _stopAnimation();
    }
  }

  void _startAnimation() {
    if (!mounted) return;
    if (widget.repeat) {
      unawaited(_controller.repeat());
    } else {
      unawaited(_controller.forward(from: 0.0));
    }
  }

  void _stopAnimation() {
    if (!mounted) return;
    _controller.stop();
    unawaited(_controller.animateTo(0.0,
        duration: const Duration(milliseconds: 180)));
  }

  @override
  void didUpdateWidget(covariant WaveButtonGlow oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
      if (_animates && widget.repeat) {
        unawaited(_controller.repeat());
      }
    }

    if (widget.animate != oldWidget.animate) {
      if (_animates) {
        _startAnimation();
      } else {
        _stopAnimation();
      }
    } else if (_animates && widget.repeat != oldWidget.repeat) {
      _startAnimation();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.glowCount <= 0) {
      return widget.child;
    }

    return RepaintBoundary(
      child: CustomPaint(
        painter: _WaveGlowPainter(
          progress: _controller,
          curve: widget.curve,
          glowCount: widget.glowCount,
          glowColor: widget.glowColor,
          glowShape: widget.glowShape,
          glowBorderRadius: widget.glowBorderRadius,
          glowRadiusFactor: widget.glowRadiusFactor,
        ),
        child: widget.child,
      ),
    );
  }
}

class _WaveGlowPainter extends CustomPainter {
  _WaveGlowPainter({
    required this.progress,
    required this.curve,
    required this.glowCount,
    required this.glowColor,
    required this.glowShape,
    required this.glowBorderRadius,
    required this.glowRadiusFactor,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Curve curve;
  final int glowCount;
  final Color glowColor;
  final BoxShape glowShape;
  final BorderRadius? glowBorderRadius;
  final double glowRadiusFactor;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0.0 || glowCount <= 0) return;

    final opacity = (0.32 * (1.0 - t)).clamp(0.0, 0.32);
    if (opacity <= 0.005) return;

    final paint = Paint()
      ..isAntiAlias = true
      ..color = glowColor.withValues(alpha: opacity)
      ..style = PaintingStyle.fill;

    final baseRadius = math.min(size.width, size.height) / 2;
    final eased = curve.transform(t);
    final center = size.center(Offset.zero);

    for (var i = 1; i <= glowCount; i++) {
      final radius = baseRadius + baseRadius * glowRadiusFactor * i * eased;
      if (glowShape == BoxShape.circle) {
        canvas.drawCircle(center, radius, paint);
      } else {
        final rect = Rect.fromCircle(center: center, radius: radius);
        final borderRadius = glowBorderRadius ?? BorderRadius.zero;
        canvas.drawRRect(borderRadius.toRRect(rect), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WaveGlowPainter oldDelegate) {
    return oldDelegate.curve != curve ||
        oldDelegate.glowCount != glowCount ||
        oldDelegate.glowColor != glowColor ||
        oldDelegate.glowShape != glowShape ||
        oldDelegate.glowBorderRadius != glowBorderRadius ||
        oldDelegate.glowRadiusFactor != glowRadiusFactor;
  }
}
