import 'dart:convert';

import 'package:curveshot/data/leaderboard/leaderboard_entry.dart';
import 'package:curveshot/data/leaderboard/leaderboard_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [LeaderboardRepository] in shared preferences, as versioned JSON.
///
/// Keeps at most [maxEntries], dropping the lowest (see [trim]). A bad
/// entry is skipped; an unreadable file is kept aside and reset, never a
/// crash.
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

  /// Reads the board. A storage error is rethrown when [forWrite] (so a
  /// change never overwrites a board it could not read) and otherwise
  /// shows an empty board.
  Future<List<LeaderboardEntry>> _read({bool forWrite = false}) async {
    final String? raw;
    try {
      raw = await _p.getString(_key);
    } on Object catch (e) {
      debugPrint('Leaderboard storage unavailable: $e');
      if (forWrite) rethrow;
      return [];
    }
    if (raw == null) return [];
    final Object? list;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?>) throw const FormatException('root');
      final version = json['version'];
      if (version is! int || version > schemaVersion) {
        throw FormatException('Unknown leaderboard version $version');
      }
      list = json['entries'];
      if (list is! List) throw const FormatException('entries');
    } on Object catch (e) {
      // The whole file is unreadable: keep a copy, start a fresh board.
      debugPrint('Leaderboard data was corrupt and has been reset: $e');
      await _p.setString('$_key.corrupt', raw);
      await _write([]);
      return [];
    }
    // One bad entry costs only itself, not the whole board.
    final entries = <LeaderboardEntry>[];
    for (final e in list) {
      try {
        entries.add(
          LeaderboardEntry.fromJson((e as Map).cast<String, Object?>()),
        );
      } on Object catch (error) {
        debugPrint('Skipped a bad leaderboard entry: $error');
      }
    }
    return entries..sort(compareEntries);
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
    final entries = await _read(forWrite: true)
      ..add(entry)
      ..sort(compareEntries);
    await _write(trim(entries, keep: entry, max: maxEntries));
  }

  /// [entries] (best first) cut to [max]. The run just saved ([keep]) is
  /// never dropped, so the player always finds it on the board, and older
  /// days' lowest runs go before today's, so Today stays complete.
  @visibleForTesting
  static List<LeaderboardEntry> trim(
    List<LeaderboardEntry> entries, {
    required LeaderboardEntry keep,
    required int max,
  }) {
    if (entries.length <= max) return entries;
    final day = keep.playedAt;
    final drop = <LeaderboardEntry>[
      for (final e in entries.reversed)
        if (e.id != keep.id && !e.isSameDay(day)) e,
      for (final e in entries.reversed)
        if (e.id != keep.id && e.isSameDay(day)) e,
    ].take(entries.length - max).toSet();
    return [
      for (final e in entries)
        if (!drop.contains(e)) e,
    ];
  }

  @override
  Future<void> delete(String id) async {
    final entries = await _read(forWrite: true)
      ..removeWhere((e) => e.id == id);
    await _write(entries);
  }

  @override
  Future<void> clearDay(DateTime now) async {
    final entries = await _read(forWrite: true)
      ..removeWhere((e) => e.isSameDay(now));
    await _write(entries);
  }

  @override
  Future<void> clear() => _write([]);
}
