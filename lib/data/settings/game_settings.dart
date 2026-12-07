import 'package:flutter/foundation.dart';

/// Graphics quality.
enum GraphicsQuality {
  /// Full glow, particles and parallax.
  high,

  /// Fewer particles and glow passes for slower devices.
  low,
}

/// Player and booth settings. Immutable; use [copyWith].
@immutable
class GameSettings {
  /// Creates settings.
  const new({
    this.musicVolume = 0.55,
    this.sfxVolume = 0.9,
    this.haptics = true,
    this.quality = GraphicsQuality.high,
    this.reduceMotion = false,
    this.showFps = false,
    this.tutorialSeen = false,
    this.lastName = '',
    this.bulletColor = 0,
  });

  /// Reads settings from JSON, falling back to defaults per field.
  factory fromJson(Map<String, Object?> json) {
    const d = GameSettings();
    double vol(Object? v, double fallback) =>
        v is num ? v.toDouble().clamp(0, 1) : fallback;
    return GameSettings(
      musicVolume: vol(json['musicVolume'], d.musicVolume),
      sfxVolume: vol(json['sfxVolume'], d.sfxVolume),
      haptics: json['haptics'] is bool ? json['haptics']! as bool : d.haptics,
      quality: json['quality'] == 'low'
          ? GraphicsQuality.low
          : GraphicsQuality.high,
      reduceMotion: json['reduceMotion'] == true,
      showFps: json['showFps'] == true,
      tutorialSeen: json['tutorialSeen'] == true,
      lastName: json['lastName'] is String ? json['lastName']! as String : '',
      bulletColor: json['bulletColor'] is int
          ? (json['bulletColor']! as int).clamp(
              0,
              GameSettings.bulletColorCount - 1,
            )
          : 0,
    );
  }

  /// Music volume, 0 to 1.
  final double musicVolume;

  /// Effects volume, 0 to 1.
  final double sfxVolume;

  /// Vibrate on hits (mobile only).
  final bool haptics;

  /// Graphics quality.
  final GraphicsQuality quality;

  /// Turns off screen shake and camera nudges.
  final bool reduceMotion;

  /// Shows the debug overlay with fps and pool sizes.
  final bool showFps;

  /// The first-run tutorial has been shown.
  final bool tutorialSeen;

  /// Last name entered, used to prefill name entry.
  final String lastName;

  /// Index of the bullet colour picked before the last run.
  final int bulletColor;

  /// How many bullet colours there are to pick from.
  static const int bulletColorCount = 6;

  /// A copy with some fields changed.
  GameSettings copyWith({
    double? musicVolume,
    double? sfxVolume,
    bool? haptics,
    GraphicsQuality? quality,
    bool? reduceMotion,
    bool? showFps,
    bool? tutorialSeen,
    String? lastName,
    int? bulletColor,
  }) => GameSettings(
    musicVolume: musicVolume ?? this.musicVolume,
    sfxVolume: sfxVolume ?? this.sfxVolume,
    haptics: haptics ?? this.haptics,
    quality: quality ?? this.quality,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    showFps: showFps ?? this.showFps,
    tutorialSeen: tutorialSeen ?? this.tutorialSeen,
    lastName: lastName ?? this.lastName,
    bulletColor: bulletColor ?? this.bulletColor,
  );

  /// JSON form.
  Map<String, Object?> toJson() => {
    'musicVolume': musicVolume,
    'sfxVolume': sfxVolume,
    'haptics': haptics,
    'quality': quality.name,
    'reduceMotion': reduceMotion,
    'showFps': showFps,
    'tutorialSeen': tutorialSeen,
    'lastName': lastName,
    'bulletColor': bulletColor,
  };
}
