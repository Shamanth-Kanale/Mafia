import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_pass_and_play/engine/role_distributor.dart';
import 'package:mafia_pass_and_play/models/game_config.dart';
import 'package:mafia_pass_and_play/models/role.dart';

void main() {
  test('Assigns exact requested role counts and one Godfather', () {
    const config = GameConfig(
      mafiaCount: 2,
      doctorCount: 1,
      detectiveCount: 1,
      jesterCount: 1,
      vigilanteCount: 1,
      bodyguardCount: 1,
    );
    final players = RoleDistributor.assignRoles(
      playerNames: ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I'],
      config: config,
      seed: 12345,
    );
    expect(players.length, 9);
    expect(players.where((p) => p.role == RoleId.mafia).length, 2);
    expect(players.where((p) => p.isGodfather).length, 1);
    expect(players.where((p) => p.role == RoleId.doctor).length, 1);
    expect(players.where((p) => p.role == RoleId.detective).length, 1);
    expect(players.where((p) => p.role == RoleId.jester).length, 1);
    expect(players.where((p) => p.role == RoleId.vigilante && p.vigilanteAmmo == 1).length, 1);
    expect(players.where((p) => p.role == RoleId.bodyguard).length, 1);
    expect(players.where((p) => p.role == RoleId.villager).length, 2);
  });
}
