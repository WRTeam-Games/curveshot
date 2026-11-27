import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';

/// Stores leaderboard entries on the device.
abstract interface class LeaderboardRepository {
  /// Every stored entry, best score first.
  Future<List<LeaderboardEntry>> getAll();

  /// The best [limit] entries.
  Future<List<LeaderboardEntry>> getTop(int limit);

  /// Saves a new entry right away.
  Future<void> add(LeaderboardEntry entry);

  /// Removes the entry with [id].
  Future<void> delete(String id);

  /// Removes every entry played on the same day as [now].
  Future<void> clearDay(DateTime now);

  /// Removes everything.
  Future<void> clear();
}

/// Orders entries best first: higher score, then longer distance, then
/// earlier run.
int compareEntries(LeaderboardEntry a, LeaderboardEntry b) {
  final s = b.score.compareTo(a.score);
  if (s != 0) return s;
  final d = b.distanceMeters.compareTo(a.distanceMeters);
  if (d != 0) return d;
  return a.playedAt.compareTo(b.playedAt);
}
