// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'dart:ui';

import 'package:flutter/material.dart';

/// Theme configuration for all `wave_player` widgets.
///
/// Integrates natively with Flutter's [ThemeData.extensions] as a
/// [ThemeExtension], and can also be scoped to any widget subtree via
/// [WavePlayerThemeScope].
@immutable
class WavePlayerTheme extends ThemeExtension<WavePlayerTheme> {
  /// Creates a [WavePlayerTheme] with explicit visual tokens.
  const WavePlayerTheme({
    required this.activeWaveformColor,
    required this.inactiveWaveformColor,
    required this.bufferedWaveformColor,
    required this.thumbColor,
    required this.thumbCenterColor,
    required this.playButtonColor,
    required this.playButtonIconColor,
    required this.glowColor,
    required this.backgroundColor,
    required this.surfaceColor,
    required this.borderColor,
    required this.textColor,
    required this.secondaryTextColor,
    required this.errorColor,
    required this.tooltipBackgroundColor,
    required this.tooltipTextColor,
    this.borderRadius = 24.0,
    this.durationTextStyle,
  });

  /// Apple Music / iOS 26 Liquid Glass light theme preset.
  factory WavePlayerTheme.light({
    Color primaryColor = const Color(0xFFFA2D48),
  }) {
    return WavePlayerTheme(
      activeWaveformColor: primaryColor,
      inactiveWaveformColor: const Color(0xFF1D1D1F).withValues(alpha: 0.24),
      bufferedWaveformColor: const Color(0xFF1D1D1F).withValues(alpha: 0.36),
      thumbColor: primaryColor,
      thumbCenterColor: Colors.white,
      playButtonColor: primaryColor,
      playButtonIconColor: Colors.white,
      glowColor: primaryColor,
      backgroundColor: const Color(0xFFF2F2F7),
      surfaceColor: const Color(0xEBFDFDFE),
      borderColor: Colors.white.withValues(alpha: 0.85),
      textColor: const Color(0xFF1D1D1F),
      secondaryTextColor: const Color(0xFF6E6E73),
      errorColor: const Color(0xFFFF3B30),
      tooltipBackgroundColor: const Color(0xE61D1D1F),
      tooltipTextColor: Colors.white,
    );
  }

  /// Apple Music / iOS 26 Liquid Glass dark theme preset.
  factory WavePlayerTheme.dark({
    Color primaryColor = const Color(0xFFFF375F),
  }) {
    final isNearWhite = primaryColor.computeLuminance() > 0.72;
    return WavePlayerTheme(
      activeWaveformColor: primaryColor,
      inactiveWaveformColor: Colors.white.withValues(alpha: 0.24),
      bufferedWaveformColor: Colors.white.withValues(alpha: 0.38),
      thumbColor: Colors.white,
      thumbCenterColor: const Color(0xFF16161C),
      playButtonColor: primaryColor,
      playButtonIconColor: isNearWhite ? const Color(0xFF16161C) : Colors.white,
      glowColor: primaryColor,
      backgroundColor: const Color(0xFF1C1C22),
      surfaceColor: const Color(0xCC181820),
      borderColor: Colors.white.withValues(alpha: 0.14),
      textColor: const Color(0xFFF5F5F7),
      secondaryTextColor: const Color(0xFFA1A1AA),
      errorColor: const Color(0xFFFF453A),
      tooltipBackgroundColor: const Color(0xF2F5F5F7),
      tooltipTextColor: const Color(0xFF1D1D1F),
    );
  }

  /// Derives a [WavePlayerTheme] automatically from a Material [ColorScheme].
  factory WavePlayerTheme.fromColorScheme(ColorScheme scheme) {
    final isDark = scheme.brightness == Brightness.dark;
    return isDark
        ? WavePlayerTheme.dark(primaryColor: scheme.primary)
        : WavePlayerTheme.light(primaryColor: scheme.primary);
  }

  /// Resolves the effective [WavePlayerTheme] for [context].
  static WavePlayerTheme of(BuildContext context) {
    final scoped = WavePlayerThemeScope.maybeOf(context);
    if (scoped != null) return scoped;

    final theme = Theme.of(context);
    final extension = theme.extension<WavePlayerTheme>();
    if (extension != null) return extension;

    return WavePlayerTheme.fromColorScheme(theme.colorScheme);
  }

  /// Color of the played portion of the waveform.
  final Color activeWaveformColor;

  /// Color of the unplayed portion of the waveform.
  final Color inactiveWaveformColor;

  /// Color of the buffered (downloaded but unplayed) waveform portion.
  final Color bufferedWaveformColor;

  /// Primary color of the draggable slider thumb.
  final Color thumbColor;

  /// Contrasting inner/ring color used by thumbs.
  final Color thumbCenterColor;

  /// Background color of the circular play/pause button.
  final Color playButtonColor;

  /// Foreground icon color inside the play/pause button.
  final Color playButtonIconColor;

  /// Color of optional glow rings around the play button while playing.
  final Color glowColor;

  /// Secondary container background color.
  final Color backgroundColor;

  /// Primary frosted/card surface color.
  final Color surfaceColor;

  /// Specular rim border color.
  final Color borderColor;

  /// Primary text color (titles, active labels).
  final Color textColor;

  /// Secondary text color (duration labels, subtitles).
  final Color secondaryTextColor;

  /// Error indicator and retry accent color.
  final Color errorColor;

  /// Background color of the hover/scrubbing timestamp tooltip.
  final Color tooltipBackgroundColor;

  /// Text color inside the hover/scrubbing timestamp tooltip.
  final Color tooltipTextColor;

  /// Corner radius for player containers and cards.
  final double borderRadius;

  /// Optional override [TextStyle] for duration labels.
  final TextStyle? durationTextStyle;

  @override
  WavePlayerTheme copyWith({
    Color? activeWaveformColor,
    Color? inactiveWaveformColor,
    Color? bufferedWaveformColor,
    Color? thumbColor,
    Color? thumbCenterColor,
    Color? playButtonColor,
    Color? playButtonIconColor,
    Color? glowColor,
    Color? backgroundColor,
    Color? surfaceColor,
    Color? borderColor,
    Color? textColor,
    Color? secondaryTextColor,
    Color? errorColor,
    Color? tooltipBackgroundColor,
    Color? tooltipTextColor,
    double? borderRadius,
    TextStyle? durationTextStyle,
  }) {
    return WavePlayerTheme(
      activeWaveformColor: activeWaveformColor ?? this.activeWaveformColor,
      inactiveWaveformColor:
          inactiveWaveformColor ?? this.inactiveWaveformColor,
      bufferedWaveformColor:
          bufferedWaveformColor ?? this.bufferedWaveformColor,
      thumbColor: thumbColor ?? this.thumbColor,
      thumbCenterColor: thumbCenterColor ?? this.thumbCenterColor,
      playButtonColor: playButtonColor ?? this.playButtonColor,
      playButtonIconColor: playButtonIconColor ?? this.playButtonIconColor,
      glowColor: glowColor ?? this.glowColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      surfaceColor: surfaceColor ?? this.surfaceColor,
      borderColor: borderColor ?? this.borderColor,
      textColor: textColor ?? this.textColor,
      secondaryTextColor: secondaryTextColor ?? this.secondaryTextColor,
      errorColor: errorColor ?? this.errorColor,
      tooltipBackgroundColor:
          tooltipBackgroundColor ?? this.tooltipBackgroundColor,
      tooltipTextColor: tooltipTextColor ?? this.tooltipTextColor,
      borderRadius: borderRadius ?? this.borderRadius,
      durationTextStyle: durationTextStyle ?? this.durationTextStyle,
    );
  }

  @override
  WavePlayerTheme lerp(
    covariant ThemeExtension<WavePlayerTheme>? other,
    double t,
  ) {
    if (other is! WavePlayerTheme) return this;
    return WavePlayerTheme(
      activeWaveformColor:
          Color.lerp(activeWaveformColor, other.activeWaveformColor, t)!,
      inactiveWaveformColor:
          Color.lerp(inactiveWaveformColor, other.inactiveWaveformColor, t)!,
      bufferedWaveformColor:
          Color.lerp(bufferedWaveformColor, other.bufferedWaveformColor, t)!,
      thumbColor: Color.lerp(thumbColor, other.thumbColor, t)!,
      thumbCenterColor:
          Color.lerp(thumbCenterColor, other.thumbCenterColor, t)!,
      playButtonColor: Color.lerp(playButtonColor, other.playButtonColor, t)!,
      playButtonIconColor:
          Color.lerp(playButtonIconColor, other.playButtonIconColor, t)!,
      glowColor: Color.lerp(glowColor, other.glowColor, t)!,
      backgroundColor: Color.lerp(backgroundColor, other.backgroundColor, t)!,
      surfaceColor: Color.lerp(surfaceColor, other.surfaceColor, t)!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      textColor: Color.lerp(textColor, other.textColor, t)!,
      secondaryTextColor:
          Color.lerp(secondaryTextColor, other.secondaryTextColor, t)!,
      errorColor: Color.lerp(errorColor, other.errorColor, t)!,
      tooltipBackgroundColor: Color.lerp(
        tooltipBackgroundColor,
        other.tooltipBackgroundColor,
        t,
      )!,
      tooltipTextColor:
          Color.lerp(tooltipTextColor, other.tooltipTextColor, t)!,
      borderRadius:
          lerpDouble(borderRadius, other.borderRadius, t) ?? borderRadius,
      durationTextStyle:
          TextStyle.lerp(durationTextStyle, other.durationTextStyle, t),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WavePlayerTheme &&
        other.activeWaveformColor == activeWaveformColor &&
        other.inactiveWaveformColor == inactiveWaveformColor &&
        other.bufferedWaveformColor == bufferedWaveformColor &&
        other.thumbColor == thumbColor &&
        other.thumbCenterColor == thumbCenterColor &&
        other.playButtonColor == playButtonColor &&
        other.playButtonIconColor == playButtonIconColor &&
        other.glowColor == glowColor &&
        other.backgroundColor == backgroundColor &&
        other.surfaceColor == surfaceColor &&
        other.borderColor == borderColor &&
        other.textColor == textColor &&
        other.secondaryTextColor == secondaryTextColor &&
        other.errorColor == errorColor &&
        other.tooltipBackgroundColor == tooltipBackgroundColor &&
        other.tooltipTextColor == tooltipTextColor &&
        other.borderRadius == borderRadius &&
        other.durationTextStyle == durationTextStyle;
  }

  @override
  int get hashCode => Object.hash(
        activeWaveformColor,
        inactiveWaveformColor,
        bufferedWaveformColor,
        thumbColor,
        thumbCenterColor,
        playButtonColor,
        playButtonIconColor,
        glowColor,
        backgroundColor,
        surfaceColor,
        borderColor,
        textColor,
        secondaryTextColor,
        errorColor,
        tooltipBackgroundColor,
        tooltipTextColor,
        borderRadius,
        durationTextStyle,
      );
}

/// Provides a scoped [WavePlayerTheme] to descendant `wave_player` widgets.
class WavePlayerThemeScope extends InheritedWidget {
  /// Creates a [WavePlayerThemeScope].
  const WavePlayerThemeScope({
    super.key,
    required this.theme,
    required super.child,
  });

  /// Theme applied to descendant `wave_player` widgets.
  final WavePlayerTheme theme;

  /// Returns the nearest [WavePlayerTheme] from an ancestor
  /// [WavePlayerThemeScope], or `null` if none exists.
  static WavePlayerTheme? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<WavePlayerThemeScope>()
        ?.theme;
  }

  @override
  bool updateShouldNotify(covariant WavePlayerThemeScope oldWidget) =>
      theme != oldWidget.theme;
}
