import 'dart:convert';

import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';
import 'package:curveshot/data/leaderboard/leaderboard_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [LeaderboardRepository] in shared preferences, as versioned JSON.
///
/// Keeps at most [maxEntries], dropping the lowest. Corrupt data is reset
/// (and logged) instead of crashing.
class PrefsLeaderboardRepository implements LeaderboardRepository {
  /// Creates the repository.
  new({this._prefs});

  /// Most entries kept.
  static const int maxEntries = 500;

  /// Current storage format version.
  static const int schemaVersion = 1;

  static const String _key = 'leaderboard';
  SharedPreferencesAsync? _prefs;
  SharedPreferencesAsync get _p => _prefs ??= SharedPreferencesAsync();

  Future<List<LeaderboardEntry>> _read() async {
    final String? raw;
    try {
      raw = await _p.getString(_key);
    } on Object catch (e) {
      debugPrint('Leaderboard storage unavailable: $e');
      return [];
    }
    if (raw == null) return [];
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?>) throw const FormatException('root');
      final version = json['version'];
      if (version is! int || version > schemaVersion) {
        throw FormatException('Unknown leaderboard version $version');
      }
      final list = json['entries'];
      if (list is! List) throw const FormatException('entries');
      final entries = [
        for (final e in list)
          LeaderboardEntry.fromJson((e as Map).cast<String, Object?>()),
      ]..sort(compareEntries);
      return entries;
    } on Object catch (e) {
      debugPrint('Leaderboard data was corrupt and has been reset: $e');
      await _write([]);
      return [];
    }
  }

  Future<void> _write(List<LeaderboardEntry> entries) => _p.setString(
    _key,
    jsonEncode({
      'version': schemaVersion,
      'entries': [for (final e in entries) e.toJson()],
    }),
  );

  @override
  Future<List<LeaderboardEntry>> getAll() => _read();

  @override
  Future<List<LeaderboardEntry>> getTop(int limit) async =>
      (await _read()).take(limit).toList();

  @override
  Future<void> add(LeaderboardEntry entry) async {
    final entries = await _read()
      ..add(entry)
      ..sort(compareEntries);
    if (entries.length > maxEntries) entries.length = maxEntries;
    await _write(entries);
  }

  @override
  Future<void> delete(String id) async {
    final entries = await _read()
      ..removeWhere((e) => e.id == id);
    await _write(entries);
  }

  @override
  Future<void> clearDay(DateTime now) async {
    final entries = await _read()
      ..removeWhere((e) => e.isSameDay(now));
    await _write(entries);
  }

  @override
  Future<void> clear() => _write([]);
}
