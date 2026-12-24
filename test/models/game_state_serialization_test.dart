import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_pass_and_play/engine/game_engine.dart';
import 'package:mafia_pass_and_play/models/game_config.dart';
import 'package:mafia_pass_and_play/models/game_state.dart';

void main() {
  test('GameState JSON round-trip preserves core fields', () {
    final original = GameEngine.startMatch(
      playerNames: ['Alice', 'Bob', 'Charlie', 'Dana', 'Eli'],
      config: const GameConfig(jesterCount: 1, bodyguardCount: 1),
      nowMs: 1700000000000,
      seed: 77,
    );

    final encoded = jsonEncode(original.toJson());
    final restored = GameState.fromJson(jsonDecode(encoded) as Map<String, dynamic>);

    expect(restored.schemaVersion, kGameStateSchemaVersion);
    expect(restored.matchId, original.matchId);
    expect(restored.players.length, 5);
    expect(restored.config.jesterCount, 1);
    expect(restored.config.bodyguardCount, 1);
    expect(restored.events.length, original.events.length);
  });

  test('GameState.fromJson rejects unsupported schemaVersion', () {
    final bad = <String, dynamic>{
      'schemaVersion': 999,
      'matchId': 'm',
      'phase': 'setup',
      'roundNumber': 1,
      'config': const GameConfig().toJson(),
      'players': const [],
    };
    expect(() => GameState.fromJson(bad), throwsFormatException);
  });
}
