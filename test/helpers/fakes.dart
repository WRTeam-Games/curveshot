import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';
import 'package:curveshot/data/leaderboard/leaderboard_notifier.dart';
import 'package:curveshot/data/leaderboard/leaderboard_repository.dart';
import 'package:curveshot/data/settings/game_settings.dart';
import 'package:curveshot/data/settings/settings_notifier.dart';
import 'package:curveshot/services/audio_service.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Leaderboard kept in memory.
class MemoryLeaderboard implements LeaderboardRepository {
  final List<LeaderboardEntry> entries = [];

  @override
  Future<void> add(LeaderboardEntry entry) async => entries
    ..add(entry)
    ..sort(compareEntries);

  @override
  Future<void> clear() async => entries.clear();

  @override
  Future<void> clearDay(DateTime now) async =>
      entries.removeWhere((e) => e.isSameDay(now));

  @override
  Future<void> delete(String id) async =>
      entries.removeWhere((e) => e.id == id);

  @override
  Future<List<LeaderboardEntry>> getAll() async => [...entries];

  @override
  Future<List<LeaderboardEntry>> getTop(int limit) async =>
      entries.take(limit).toList();
}

/// Settings kept in memory.
class MemorySettings implements SettingsStore {
  new([this.value = const GameSettings(tutorialSeen: true)]);

  GameSettings value;

  @override
  Future<GameSettings> load() async => value;

  @override
  Future<void> save(GameSettings settings) async => value = settings;
}

/// Provider overrides for widget tests: silent audio, memory storage.
List<Override> testOverrides({
  MemoryLeaderboard? board,
  MemorySettings? settings,
}) => [
  audioServiceProvider.overrideWithValue(const SilentAudioService()),
  leaderboardRepositoryProvider.overrideWithValue(board ?? MemoryLeaderboard()),
  settingsStoreProvider.overrideWithValue(settings ?? MemorySettings()),
];

/// A leaderboard entry with defaults.
LeaderboardEntry entry(String name, int score, {DateTime? at, String? id}) =>
    LeaderboardEntry(
      id: id ?? '$name-$score-${at?.millisecondsSinceEpoch ?? 0}',
      name: name,
      score: score,
      distanceMeters: score ~/ 2,
      badKills: 1,
      goodHits: 0,
      propsBroken: 2,
      bestCombo: 2,
      seed: 7,
      playedAt: at ?? DateTime.now(),
      appVersion: 'test',
    );
