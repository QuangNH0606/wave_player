// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../theme/wave_player_theme.dart';
import 'wave_button_glow.dart';

/// Accessible, animated play/pause/loading/retry button for audio players.
///
/// Uses Material's morphing [AnimatedIcons.play_pause] with animated concentric
/// glow rings ([WaveButtonGlow]) and a soft elevation shadow by default, while
/// supporting safe partial custom icon overrides ([playIcon] / [pauseIcon]),
/// custom [animatedIcon], loading indicator, and error retry state.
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
    this.animationDuration = const Duration(milliseconds: 280),
    this.showGlow = true,
    this.glowColor,
    this.glowDuration = const Duration(milliseconds: 1100),
    this.glowRadiusFactor = 0.22,
    this.glowCount = 2,
    this.showShadow = true,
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
    // A stalled track (playing + loading) must stay pausable.
    final effectiveOnTap = widget.isLoading && !widget.isPlaying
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
                  child: _buildIconContent(fgColor),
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

  Widget _buildIconContent(Color fgColor) {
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

    return AnimatedIcon(
      icon: widget.animatedIcon ?? AnimatedIcons.play_pause,
      progress: _iconController,
      color: fgColor,
      size: iconSize * 1.15,
    );
  }
}
