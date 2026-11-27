import 'package:curveshot/app/palette.dart';
import 'package:flutter/material.dart';

/// Builds the app-wide dark neon theme.
ThemeData buildTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    fontFamily: 'Orbitron',
    colorScheme: const ColorScheme.dark(
      primary: Palette.cyan,
      secondary: Palette.magenta,
      surface: Palette.navy,
      error: Palette.danger,
    ),
    scaffoldBackgroundColor: Palette.night,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: Palette.white,
      displayColor: Palette.white,
    ),
  );
}

/// Glow shadows for neon text in [color].
List<Shadow> neonShadows(Color color, {double strength = 1}) => [
  Shadow(color: color.withValues(alpha: 0.9), blurRadius: 6 * strength),
  Shadow(color: color.withValues(alpha: 0.6), blurRadius: 18 * strength),
  Shadow(color: color.withValues(alpha: 0.35), blurRadius: 36 * strength),
];
