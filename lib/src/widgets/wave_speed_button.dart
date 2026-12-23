// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../theme/wave_player_theme.dart';

/// Compact precision pill button that cycles playback speed through
/// configurable presets (defaults to `1x`, `1.25x`, `1.5x`, `2x`).
class WaveSpeedButton extends StatelessWidget {
  /// Creates a [WaveSpeedButton].
  const WaveSpeedButton({
    super.key,
    required this.speed,
    required this.onSpeedChanged,
    this.speeds = const [1.0, 1.25, 1.5, 2.0],
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.textStyle,
    this.compact = false,
  }) : assert(speeds.length > 0, 'speeds must not be empty');

  /// Current playback speed multiplier.
  final double speed;

  /// Invoked with the next speed in [speeds] when tapped.
  final ValueChanged<double> onSpeedChanged;

  /// Ordered list of speeds to cycle through.
  final List<double> speeds;

  /// Optional pill background color override.
  final Color? backgroundColor;

  /// Optional text color override.
  final Color? foregroundColor;

  /// Optional border color override.
  final Color? borderColor;

  /// Optional text style override.
  final TextStyle? textStyle;

  /// Uses tighter padding and smaller typography for chat bubbles and compact bars.
  final bool compact;

  /// Formats a numeric speed value cleanly (e.g. `1.0` -> `'1x'`, `1.25` -> `'1.25x'`).
  static String formatSpeed(double speed) {
    if (speed == speed.roundToDouble()) {
      return '${speed.toInt()}x';
    }
    final formatted =
        speed.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return '${formatted}x';
  }

  double _nextSpeed() {
    final currentIndex = speeds.indexWhere((s) => (s - speed).abs() < 0.01);
    if (currentIndex == -1 || currentIndex == speeds.length - 1) {
      return speeds.first;
    }
    return speeds[currentIndex + 1];
  }

  @override
  Widget build(BuildContext context) {
    final theme = WavePlayerTheme.of(context);
    final label = formatSpeed(speed);
    final isBoosted = (speed - 1.0).abs() >= 0.01;

    final effectiveBg = backgroundColor ??
        (isBoosted
            ? theme.activeWaveformColor.withValues(alpha: 0.12)
            : theme.textColor.withValues(alpha: 0.055));
    final effectiveFg = foregroundColor ??
        (isBoosted ? theme.activeWaveformColor : theme.textColor);

    return Semantics(
      button: true,
      label: 'Playback speed $label',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: effectiveBg,
          borderRadius: BorderRadius.circular(compact ? 6 : 8),
          border: borderColor != null ? Border.all(color: borderColor!) : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(compact ? 6 : 8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSpeedChanged(_nextSpeed()),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 6 : 8,
                vertical: compact ? 2 : 4,
              ),
              child: Text(
                label,
                style: (textStyle ??
                        TextStyle(
                          fontSize: compact ? 10.5 : 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                          color: effectiveFg,
                        ))
                    .copyWith(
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
