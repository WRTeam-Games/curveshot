import 'dart:ui';

/// The limited dark-neon palette shared by the game and the UI.
///
/// The level is one material: near-black steel with a cool cyan rim.
/// Anything that hurts glows hot pink-red only on its dangerous edges, and
/// anything worth points glows warm gold or orange.
abstract final class Palette {
  /// Deepest background, almost black.
  static const Color night = Color(0xFF020107);

  /// Background navy.
  static const Color navy = Color(0xFF060414);

  /// Background violet (bottom of the sky).
  static const Color violet = Color(0xFF110626);

  /// Structure fill: floor, ceiling and every solid obstacle.
  static const Color ground = Color(0xFF0A0818);

  /// Lighter structure face for panels and bevels.
  static const Color steel = Color(0xFF141029);

  /// The level's rim light on every structural edge.
  static const Color rim = Color(0xFF3FD8F0);

  /// Primary neon: cyan (UI and the bullet trail).
  static const Color cyan = Color(0xFF2CEBFF);

  /// Secondary neon: magenta.
  static const Color magenta = Color(0xFFFF3EC8);

  /// Hazard glow: spike tips, saw and cog teeth, pillar heads.
  static const Color hazard = Color(0xFFFF2E63);

  /// Accent: bullet tip orange.
  static const Color orange = Color(0xFFFFA62B);

  /// Accent: hot yellow highlight.
  static const Color gold = Color(0xFFFFD86B);

  /// Bad guys (the ones to shoot): acid lime, so they never look like the
  /// hazard-red obstacles, the cyan good guys or the gold props.
  static const Color enemy = Color(0xFFB8FF3C);

  /// Target boards: electric violet, apart from every other colour in play.
  static const Color target = Color(0xFFB46CFF);

  /// Bad news: penalties and errors.
  static const Color danger = Color(0xFFFF4D4D);

  /// Plain glow white.
  static const Color white = Color(0xFFF4F1FF);

  /// Muted text and disabled UI.
  static const Color muted = Color(0xFF7A72A6);
}
