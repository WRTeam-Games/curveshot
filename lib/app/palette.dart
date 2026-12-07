import 'dart:ui';

/// The blue and pink neon palette shared by the game and the UI.
///
/// The world and the UI are electric blue with hot pink accents. Colour
/// still carries meaning in play, backed up by shape and motion:
/// - **pink hurts**: every hazard is hot pink, spiky and pulsing;
/// - **bad guys** are red-orange angular robots with a visor and horns;
/// - **good guys** are warm white, round, hands up, with a halo;
/// - **targets** are gold rings with a turning crosshair.
abstract final class Palette {
  /// Deepest background, almost black with a blue cast.
  static const Color night = Color(0xFF03020C);

  /// Background navy.
  static const Color navy = Color(0xFF070A20);

  /// Background violet (bottom of the sky, where blue meets pink).
  static const Color violet = Color(0xFF1A0B3A);

  /// Structure fill: floor, ceiling and every solid obstacle.
  static const Color ground = Color(0xFF060818);

  /// Lighter structure face for panels and bevels.
  static const Color steel = Color(0xFF0E1330);

  /// The level's rim light on every structural edge: electric blue.
  static const Color rim = Color(0xFF2F8BFF);

  /// Electric blue, the world's main neon.
  static const Color blue = Color(0xFF2F8BFF);

  /// Primary UI neon: icy cyan-blue.
  static const Color cyan = Color(0xFF00E5FF);

  /// Secondary neon: hot pink.
  static const Color magenta = Color(0xFFFF2EA6);

  /// Hazard glow: everything that hurts is hot pink.
  static const Color hazard = Color(0xFFFF2E88);

  /// Accent: warm orange.
  static const Color orange = Color(0xFFFFA62B);

  /// Accent: gold.
  static const Color gold = Color(0xFFFFD23F);

  /// Bad guys (the ones to shoot): red-orange.
  static const Color enemy = Color(0xFFFF5A2E);

  /// Good guys (don't shoot): warm white.
  static const Color friend = Color(0xFFFFF1D6);

  /// Target boards: gold.
  static const Color target = Color(0xFFFFD23F);

  /// Bad news: penalties and errors.
  static const Color danger = Color(0xFFFF4D6D);

  /// Plain glow white.
  static const Color white = Color(0xFFF4F6FF);

  /// Muted text and disabled UI.
  static const Color muted = Color(0xFF7480B8);

  /// The bullet colours a player can pick before a run. The first is the
  /// default.
  static const List<Color> bulletColors = [
    cyan,
    magenta,
    Color(0xFFA66BFF),
    gold,
    Color(0xFF7CFF4F),
    Color(0xFFFFFFFF),
  ];

  /// Display names for [bulletColors], same order.
  static const List<String> bulletColorNames = [
    'Ice',
    'Pink',
    'Violet',
    'Gold',
    'Lime',
    'White',
  ];

  /// Mixes [c] toward white by [t] (0 keeps [c]). Used for the white-hot
  /// core of a neon line.
  static Color hot(Color c, [double t = 0.6]) => Color.from(
    alpha: c.a,
    red: c.r + (1 - c.r) * t,
    green: c.g + (1 - c.g) * t,
    blue: c.b + (1 - c.b) * t,
  );
}
