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
    sliderTheme: const SliderThemeData(
      trackHeight: 8,
      activeTrackColor: Palette.cyan,
      inactiveTrackColor: Palette.steel,
      thumbColor: Palette.white,
      overlayColor: Color(0x332CEBFF),
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 12),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.night : Palette.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.cyan : Palette.steel,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.cyan : Palette.muted,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? Palette.night : Palette.cyan,
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? Palette.cyan : Palette.ground,
        ),
        iconColor: const WidgetStatePropertyAll(Palette.night),
        side: const WidgetStatePropertyAll(
          BorderSide(color: Palette.cyan, width: 1.5),
        ),
      ),
    ),
  );
}

/// Glow shadows for neon text in [color].
List<Shadow> neonShadows(Color color, {double strength = 1}) => [
  Shadow(color: color.withValues(alpha: 0.7), blurRadius: 4 * strength),
  Shadow(color: color.withValues(alpha: 0.35), blurRadius: 12 * strength),
  Shadow(color: color.withValues(alpha: 0.15), blurRadius: 24 * strength),
];
