import 'package:curveshot/app/palette.dart';
import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';
import 'package:curveshot/data/leaderboard/leaderboard_repository.dart';
import 'package:curveshot/data/leaderboard/prefs_leaderboard_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Leaderboard storage. Overridden in tests.
final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => PrefsLeaderboardRepository(),
);

/// Every leaderboard entry, best first.
final leaderboardProvider =
    AsyncNotifierProvider<LeaderboardNotifier, List<LeaderboardEntry>>(
      LeaderboardNotifier.new,
    );

/// Loads and changes the leaderboard.
class LeaderboardNotifier extends AsyncNotifier<List<LeaderboardEntry>> {
  LeaderboardRepository get _repo => ref.read(leaderboardRepositoryProvider);

  @override
  Future<List<LeaderboardEntry>> build() => _repo.getAll();

  Future<void> _reload() async => state = AsyncData(await _repo.getAll());

  /// Saves a new entry and returns its 1-based all-time rank.
  Future<int> add(LeaderboardEntry entry) async {
    await _repo.add(entry);
    await _reload();
    final list = state.value ?? const [];
    final i = list.indexWhere((e) => e.id == entry.id);
    return i < 0 ? list.length + 1 : i + 1;
  }

  /// Deletes one entry.
  Future<void> delete(String id) async {
    await _repo.delete(id);
    await _reload();
  }

  /// Clears today's entries.
  Future<void> clearToday() async {
    await _repo.clearDay(DateTime.now());
    await _reload();
  }

  /// Clears everything.
  Future<void> clearAll() async {
    await _repo.clear();
    await _reload();
  }
}

/// Builds a CSV of [entries] for staff export.
String leaderboardCsv(List<LeaderboardEntry> entries) {
  String cell(Object v) {
    final s = '$v';
    return s.contains(RegExp('[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  final b = StringBuffer(
    'rank,name,score,distance_m,bad_kills,good_hits,props,best_combo,'
    'played_at,seed,app_version,bullet\n',
  );
  for (var i = 0; i < entries.length; i++) {
    final e = entries[i];
    b.writeln(
      [
        i + 1,
        e.name,
        e.score,
        e.distanceMeters,
        e.badKills,
        e.goodHits,
        e.propsBroken,
        e.bestCombo,
        e.playedAt.toIso8601String(),
        e.seed,
        e.appVersion,
        Palette.bulletColorNames[e.bulletColor.clamp(
          0,
          Palette.bulletColorNames.length - 1,
        )],
      ].map(cell).join(','),
    );
  }
  return b.toString();
}
