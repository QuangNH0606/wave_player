// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../theme/wave_player_theme.dart';

/// Display format options for [WaveDurationText].
enum WaveDurationDisplayMode {
  /// Shows elapsed playback time while playing/seeking, or total duration when
  /// idle at `00:00`.
  elapsed,

  /// Always shows the total track duration.
  total,

  /// Shows both elapsed and total duration (e.g. `01:24 / 04:10`).
  elapsedAndTotal,

  /// Shows remaining time prefixed with a minus sign (e.g. `-02:46`).
  remaining,
}

/// Formatted tabular duration label supporting `mm:ss` and `hh:mm:ss` (for
/// tracks of one hour or longer) without horizontal jitter.
class WaveDurationText extends StatelessWidget {
  /// Creates a [WaveDurationText].
  const WaveDurationText({
    super.key,
    required this.position,
    required this.duration,
    this.mode = WaveDurationDisplayMode.elapsed,
    this.style,
    this.isLoading = false,
  });

  /// Current playback position.
  final Duration position;

  /// Total audio duration.
  final Duration duration;

  /// How the time string should be formatted.
  final WaveDurationDisplayMode mode;

  /// Optional text style override.
  final TextStyle? style;

  /// When `true` and [duration] is zero, shows `--:--` as a loading placeholder.
  final bool isLoading;

  /// Formats [duration] as `mm:ss`, or `hh:mm:ss` when `duration >= 1 hour` or
  /// [forceHours] is `true`.
  static String format(Duration duration, {bool forceHours = false}) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inHours;
    final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');

    if (hours > 0 || forceHours) {
      final hoursStr = hours.toString().padLeft(2, '0');
      return '$hoursStr:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  String _resolveLabel() {
    if (isLoading && duration == Duration.zero) {
      return '--:--';
    }

    final forceHours = duration.inHours > 0;
    switch (mode) {
      case WaveDurationDisplayMode.total:
        return format(duration, forceHours: forceHours);

      case WaveDurationDisplayMode.elapsed:
        final display = (position == Duration.zero && duration > Duration.zero)
            ? duration
            : position;
        return format(display, forceHours: forceHours);

      case WaveDurationDisplayMode.elapsedAndTotal:
        return '${format(position, forceHours: forceHours)} / '
            '${format(duration, forceHours: forceHours)}';

      case WaveDurationDisplayMode.remaining:
        final rem = duration - position;
        final safeRem = rem.isNegative ? Duration.zero : rem;
        return '-${format(safeRem, forceHours: forceHours)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = WavePlayerTheme.of(context);
    final baseStyle = style ??
        theme.durationTextStyle ??
        TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: theme.secondaryTextColor,
          height: 1.3,
        );

    return Text(
      _resolveLabel(),
      maxLines: 1,
      softWrap: false,
      style: baseStyle.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
