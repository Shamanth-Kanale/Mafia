import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_state.dart';
import '../models/player_group.dart';

class AppSettings {
  const AppSettings({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.releaseToHideEnabled = false,
    this.dimNightScreen = false,
  });

  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool releaseToHideEnabled;
  final bool dimNightScreen;

  AppSettings copyWith({
    bool? soundEnabled,
    bool? hapticsEnabled,
    bool? releaseToHideEnabled,
    bool? dimNightScreen,
  }) {
    return AppSettings(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      releaseToHideEnabled: releaseToHideEnabled ?? this.releaseToHideEnabled,
      dimNightScreen: dimNightScreen ?? this.dimNightScreen,
    );
  }

  Map<String, dynamic> toJson() => {
        'soundEnabled': soundEnabled,
        'hapticsEnabled': hapticsEnabled,
        'releaseToHideEnabled': releaseToHideEnabled,
        'dimNightScreen': dimNightScreen,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
      releaseToHideEnabled: json['releaseToHideEnabled'] as bool? ?? false,
      dimNightScreen: json['dimNightScreen'] as bool? ?? false,
    );
  }
}

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const _activeGameKey = 'mafia_active_game_v1';
  static const _playerGroupsKey = 'mafia_player_groups_v1';
  static const _lastPlayersKey = 'mafia_last_players_v1';
  static const _settingsKey = 'mafia_settings_v1';

  GameState? loadActiveGame() {
    final raw = _prefs.getString(_activeGameKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final state = GameState.fromJson(decoded);
      return state.isResumable ? state : null;
    } catch (_) {
      // Corrupt or incompatible schema: safely hide Quick Resume instead of crashing.
      return null;
    }
  }

  Future<void> saveActiveGame(GameState? state) async {
    if (state == null || !state.isResumable) {
      await _prefs.remove(_activeGameKey);
      return;
    }
    await _prefs.setString(_activeGameKey, jsonEncode(state.toJson()));
  }

  List<String> loadLastPlayers() {
    return _prefs.getStringList(_lastPlayersKey) ?? const [];
  }

  Future<void> saveLastPlayers(List<String> names) async {
    await _prefs.setStringList(_lastPlayersKey, names);
  }

  List<PlayerGroup> loadPlayerGroups() {
    final raw = _prefs.getString(_playerGroupsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => PlayerGroup.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> savePlayerGroups(List<PlayerGroup> groups) async {
    final encoded = jsonEncode(groups.map((g) => g.toJson()).toList());
    await _prefs.setString(_playerGroupsKey, encoded);
  }

  AppSettings loadSettings() {
    final raw = _prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }
}
