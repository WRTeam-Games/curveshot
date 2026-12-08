import 'package:flutter/foundation.dart';

/// One finished run on the leaderboard. Every run gets its own entry and
/// names may repeat.
@immutable
class LeaderboardEntry {
  /// Creates an entry.
  const new({
    required this.id,
    required this.name,
    required this.score,
    required this.distanceMeters,
    required this.badKills,
    required this.goodHits,
    required this.propsBroken,
    required this.bestCombo,
    required this.seed,
    required this.playedAt,
    required this.appVersion,
    this.bulletColor = 0,
  });

  /// Reads an entry from JSON. Throws [FormatException] when a field is
  /// missing or the wrong type.
  factory fromJson(Map<String, Object?> j) {
    T need<T>(String key) {
      final v = j[key];
      if (v is T) return v;
      throw FormatException('Bad leaderboard field "$key"');
    }

    return LeaderboardEntry(
      id: need<String>('id'),
      name: need<String>('name'),
      score: need<int>('score'),
      distanceMeters: need<int>('distanceMeters'),
      badKills: need<int>('badKills'),
      goodHits: need<int>('goodHits'),
      propsBroken: need<int>('propsBroken'),
      bestCombo: need<int>('bestCombo'),
      seed: need<int>('seed'),
      playedAt: DateTime.parse(need<String>('playedAt')),
      appVersion: need<String>('appVersion'),
      // Older entries were saved before bullet colours existed.
      bulletColor: j['bulletColor'] is int ? j['bulletColor']! as int : 0,
    );
  }

  /// Unique id.
  final String id;

  /// Player name, 1 to 12 characters.
  final String name;

  /// Final score.
  final int score;

  /// Distance in whole meters.
  final int distanceMeters;

  /// Bad guys killed.
  final int badKills;

  /// Good guys hit.
  final int goodHits;

  /// Props broken.
  final int propsBroken;

  /// Highest combo multiplier.
  final int bestCombo;

  /// Level seed of the run.
  final int seed;

  /// When the run ended (local time).
  final DateTime playedAt;

  /// App version that recorded it.
  final String appVersion;

  /// Index of the bullet colour the run was played with (see
  /// `Palette.bulletColors`). 0 for runs saved before colours existed.
  final int bulletColor;

  /// JSON form.
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'score': score,
    'distanceMeters': distanceMeters,
    'badKills': badKills,
    'goodHits': goodHits,
    'propsBroken': propsBroken,
    'bestCombo': bestCombo,
    'seed': seed,
    'playedAt': playedAt.toIso8601String(),
    'appVersion': appVersion,
    'bulletColor': bulletColor,
  };

  /// True when played on the same calendar day as [now].
  bool isSameDay(DateTime now) =>
      playedAt.year == now.year &&
      playedAt.month == now.month &&
      playedAt.day == now.day;
}
