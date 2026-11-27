import 'dart:ui';

/// The limited dark-neon palette shared by the game and the UI.
abstract final class Palette {
  /// Deepest background navy.
  static const Color night = Color(0xFF070418);

  /// Background navy.
  static const Color navy = Color(0xFF0E0830);

  /// Background violet.
  static const Color violet = Color(0xFF2A0B5E);

  /// Floor and ceiling fill.
  static const Color ground = Color(0xFF130A36);

  /// Primary neon: cyan.
  static const Color cyan = Color(0xFF2CEBFF);

  /// Secondary neon: magenta.
  static const Color magenta = Color(0xFFFF3EC8);

  /// Accent: bullet tip orange.
  static const Color orange = Color(0xFFFFA62B);

  /// Accent: hot yellow highlight.
  static const Color gold = Color(0xFFFFD86B);

  /// Bad news and bad guys.
  static const Color danger = Color(0xFFFF4D4D);

  /// Plain glow white.
  static const Color white = Color(0xFFF4F1FF);

  /// Muted text and disabled UI.
  static const Color muted = Color(0xFF8A80B8);
}
