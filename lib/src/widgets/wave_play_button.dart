import 'package:flutter/material.dart';

import '../theme/wave_player_theme.dart';
import 'wave_button_glow.dart';

/// Accessible, precision-crafted play/pause/loading/retry button for audio
/// players.
///
/// Renders an optically centered rounded Play triangle and balanced Pause bars
/// by default (avoiding Material's visually off-center default play triangle),
/// with tactile press scaling, safe partial custom icon overrides, loading
/// indicator, error retry state, and opt-in glow rings via [WaveButtonGlow].
class WavePlayButton extends StatefulWidget {
  /// Creates a [WavePlayButton].
  const WavePlayButton({
    super.key,
    required this.isPlaying,
    this.isLoading = false,
    this.hasError = false,
    this.onPressed,
    this.onRetry,
    this.size = 44.0,
    this.backgroundColor,
    this.iconColor,
    this.playIcon,
    this.pauseIcon,
    this.animatedIcon,
    this.iconSize,
    this.animationDuration = const Duration(milliseconds: 200),
    this.showGlow = false,
    this.glowColor,
    this.glowDuration = const Duration(milliseconds: 1100),
    this.glowRadiusFactor = 0.20,
    this.glowCount = 2,
    this.showShadow = false,
    this.semanticPlayLabel = 'Play audio',
    this.semanticPauseLabel = 'Pause audio',
    this.semanticRetryLabel = 'Retry loading audio',
  });

  /// Whether audio is currently playing.
  final bool isPlaying;

  /// Whether audio is loading or buffering.
  final bool isLoading;

  /// Whether playback failed and should offer a retry action.
  final bool hasError;

  /// Called when the user taps the button in ready/playing/paused states.
  final VoidCallback? onPressed;

  /// Called when the user taps the button while [hasError] is `true`.
  final VoidCallback? onRetry;

  /// Diameter of the circular button.
  final double size;

  /// Override background color of the circular button.
  final Color? backgroundColor;

  /// Override foreground icon color.
  final Color? iconColor;

  /// Optional custom widget displayed when paused.
  final Widget? playIcon;

  /// Optional custom widget displayed when playing.
  final Widget? pauseIcon;

  /// Optional [AnimatedIconData] override if morphing Material icon is desired.
  final AnimatedIconData? animatedIcon;

  /// Override size of the icon.
  final double? iconSize;

  /// Duration of the play/pause transition.
  final Duration animationDuration;

  /// Whether to show animated concentric glow rings while [isPlaying].
  final bool showGlow;

  /// Override color of the glow rings.
  final Color? glowColor;

  /// Duration of one glow ring cycle.
  final Duration glowDuration;

  /// Expansion factor for the glow rings.
  final double glowRadiusFactor;

  /// Number of glow rings.
  final int glowCount;

  /// Whether to render a subtle neutral drop shadow beneath the button.
  final bool showShadow;

  /// Accessibility label announced when paused.
  final String semanticPlayLabel;

  /// Accessibility label announced when playing.
  final String semanticPauseLabel;

  /// Accessibility label announced when in error state.
  final String semanticRetryLabel;

  @override
  State<WavePlayButton> createState() => _WavePlayButtonState();
}

class _WavePlayButtonState extends State<WavePlayButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _iconController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _iconController = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
      value: widget.isPlaying ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant WavePlayButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationDuration != oldWidget.animationDuration) {
      _iconController.duration = widget.animationDuration;
    }
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _iconController.forward();
      } else {
        _iconController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _iconController.dispose();
    super.dispose();
  }

  double get _effectiveIconSize {
    final maxAllowed = (widget.size * 0.72).clamp(12.0, 44.0);
    final requested = widget.iconSize ?? (widget.size * 0.42);
    return requested.clamp(12.0, maxAllowed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = WavePlayerTheme.of(context);
    final bgColor = widget.hasError
        ? theme.errorColor
        : (widget.backgroundColor ?? theme.playButtonColor);
    final fgColor = widget.iconColor ?? theme.playButtonIconColor;
    final effectiveOnTap = widget.isLoading
        ? null
        : (widget.hasError
            ? (widget.onRetry ?? widget.onPressed)
            : widget.onPressed);

    final semanticLabel = widget.hasError
        ? widget.semanticRetryLabel
        : (widget.isPlaying
            ? widget.semanticPauseLabel
            : widget.semanticPlayLabel);

    final dpr = MediaQuery.devicePixelRatioOf(context);
    // Razor-sharp 0.85px analytical AA rim with solid flat color (zero glossy plastic dome).
    final edgeStop = (1.0 -
        ((0.85 / (dpr > 0 ? dpr : 1.0)) / (widget.size * 0.5))
            .clamp(0.004, 0.025));

    Widget button = Semantics(
      button: true,
      enabled: effectiveOnTap != null,
      label: semanticLabel,
      child: AnimatedScale(
        scale: _isPressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              stops: [0.0, edgeStop, 1.0],
              colors: [
                bgColor,
                bgColor,
                bgColor.withValues(alpha: 0.0),
              ],
            ),
            boxShadow: widget.showShadow
                ? [
                    BoxShadow(
                      color: bgColor.withValues(alpha: 0.24),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: effectiveOnTap,
              onTapDown: effectiveOnTap != null
                  ? (_) => setState(() => _isPressed = true)
                  : null,
              onTapUp: (_) {
                if (_isPressed) setState(() => _isPressed = false);
              },
              onTapCancel: () {
                if (_isPressed) setState(() => _isPressed = false);
              },
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Center(
                  child: _buildIconContent(fgColor, dpr),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.showGlow && !widget.hasError) {
      button = WaveButtonGlow(
        animate: widget.isPlaying && !widget.isLoading,
        glowColor: widget.glowColor ?? theme.glowColor,
        duration: widget.glowDuration,
        glowRadiusFactor: widget.glowRadiusFactor,
        glowCount: widget.glowCount,
        child: button,
      );
    }

    return button;
  }

  Widget _buildIconContent(Color fgColor, double dpr) {
    final iconSize = _effectiveIconSize;

    if (widget.isLoading) {
      final spinnerSize = (iconSize * 0.85).clamp(12.0, 22.0);
      return SizedBox(
        width: spinnerSize,
        height: spinnerSize,
        child: CircularProgressIndicator(
          strokeWidth: 2.0,
          strokeCap: StrokeCap.round,
          valueColor: AlwaysStoppedAnimation<Color>(fgColor),
        ),
      );
    }

    if (widget.hasError) {
      return Icon(
        Icons.refresh_rounded,
        color: fgColor,
        size: iconSize * 1.1,
      );
    }

    if (widget.playIcon != null || widget.pauseIcon != null) {
      final playChild = widget.playIcon ??
          Icon(Icons.play_arrow_rounded, color: fgColor, size: iconSize * 1.2);
      final pauseChild = widget.pauseIcon ??
          Icon(Icons.pause_rounded, color: fgColor, size: iconSize * 1.1);

      return AnimatedSwitcher(
        duration: widget.animationDuration,
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.86, end: 1.0).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey<bool>(widget.isPlaying),
          child: widget.isPlaying ? pauseChild : playChild,
        ),
      );
    }

    if (widget.animatedIcon != null) {
      return AnimatedIcon(
        icon: widget.animatedIcon!,
        progress: _iconController,
        color: fgColor,
        size: iconSize * 1.15,
      );
    }

    // Precision optically-centered rounded Play / Pause glyph (Apple Music / Spotify feel).
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 160),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.78, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: CustomPaint(
        key: ValueKey<bool>(widget.isPlaying),
        size: Size.square(iconSize),
        painter: _OpticalPlayPausePainter(
          isPlaying: widget.isPlaying,
          color: fgColor,
          dpr: dpr,
        ),
      ),
    );
  }
}

/// Draws an optically centered rounded Play triangle (nudged right so its visual
/// center of mass sits dead-center in a circle) and crisp balanced Pause pills.
class _OpticalPlayPausePainter extends CustomPainter {
  const _OpticalPlayPausePainter({
    required this.isPlaying,
    required this.color,
    required this.dpr,
  });

  final bool isPlaying;
  final Color color;
  final double dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    if (isPlaying) {
      final safeDpr = dpr > 0 ? dpr : 1.0;
      double snap(double v) => (v * safeDpr).roundToDouble() / safeDpr;
      final barW = snap(size.width * 0.27);
      final barH = snap(size.height * 0.84);
      final gap = snap(size.width * 0.22);
      final top = snap((size.height - barH) / 2);
      final left1 = snap((size.width - (barW * 2 + gap)) / 2);
      final left2 = left1 + barW + gap;
      final r = Radius.circular(barW * 0.42);

      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(left1, top, barW, barH), r),
        paint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(left2, top, barW, barH), r),
        paint,
      );
      return;
    }

    // Optically centered rounded triangle shifted ~9% right.
    final w = size.width;
    final h = size.height;
    final left = w * 0.18;
    final right = w * 0.90;
    final top = h * 0.10;
    final bottom = h * 0.90;
    final midY = h * 0.50;
    final corner = w * 0.11;

    final path = Path()
      ..moveTo(left, top + corner)
      ..quadraticBezierTo(left, top, left + corner * 1.15, top + corner * 0.52)
      ..lineTo(right - corner * 1.1, midY - corner * 0.58)
      ..quadraticBezierTo(
        right,
        midY,
        right - corner * 1.1,
        midY + corner * 0.58,
      )
      ..lineTo(left + corner * 1.15, bottom - corner * 0.52)
      ..quadraticBezierTo(left, bottom, left, bottom - corner)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _OpticalPlayPausePainter oldDelegate) =>
      oldDelegate.isPlaying != isPlaying ||
      oldDelegate.color != color ||
      oldDelegate.dpr != dpr;
}
