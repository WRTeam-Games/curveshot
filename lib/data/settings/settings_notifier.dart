import 'dart:convert';

import 'package:curveshot/data/settings/game_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where settings are stored.
abstract interface class SettingsStore {
  /// Loads settings, or defaults when there are none or they are corrupt.
  Future<GameSettings> load();

  /// Saves settings.
  Future<void> save(GameSettings settings);
}

/// [SettingsStore] in shared preferences, as JSON.
class PrefsSettingsStore implements SettingsStore {
  /// Creates the store.
  new({this._prefs});

  static const String _key = 'settings.v1';
  SharedPreferencesAsync? _prefs;
  SharedPreferencesAsync get _p => _prefs ??= SharedPreferencesAsync();

  @override
  Future<GameSettings> load() async {
    try {
      final raw = await _p.getString(_key);
      if (raw == null) return const GameSettings();
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?>) return const GameSettings();
      return GameSettings.fromJson(json);
    } on Object catch (e) {
      debugPrint('Settings were unreadable, using defaults: $e');
      return const GameSettings();
    }
  }

  @override
  Future<void> save(GameSettings settings) =>
      _p.setString(_key, jsonEncode(settings.toJson()));
}

/// Settings storage. Overridden in tests.
final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => PrefsSettingsStore(),
);

/// The current settings.
final settingsProvider = AsyncNotifierProvider<SettingsNotifier, GameSettings>(
  SettingsNotifier.new,
);

/// Loads, holds and saves [GameSettings].
class SettingsNotifier extends AsyncNotifier<GameSettings> {
  @override
  Future<GameSettings> build() => ref.read(settingsStoreProvider).load();

  /// Current value, or defaults while loading.
  GameSettings get current => state.value ?? const GameSettings();

  /// Applies [edit] without saving: for a slider while it is dragged.
  /// Follow it with [change] when the drag ends.
  void preview(GameSettings Function(GameSettings) edit) =>
      state = AsyncData(edit(current));

  /// Applies [change] and saves.
  Future<void> change(GameSettings Function(GameSettings) edit) async {
    final next = edit(current);
    state = AsyncData(next);
    await ref.read(settingsStoreProvider).save(next);
  }
}
