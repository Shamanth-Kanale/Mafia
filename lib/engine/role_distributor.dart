import 'dart:math';

import '../models/game_config.dart';
import '../models/player.dart';
import '../models/role.dart';

class RoleDistributor {
  static List<Player> assignRoles({
    required List<String> playerNames,
    required GameConfig config,
    required int seed,
  }) {
    final trimmed = playerNames.map((n) => n.trim()).toList(growable: false);
    final pool = <RoleId>[
      for (var i = 0; i < config.mafiaCount; i++) RoleId.mafia,
      for (var i = 0; i < config.doctorCount; i++) RoleId.doctor,
      for (var i = 0; i < config.detectiveCount; i++) RoleId.detective,
      for (var i = 0; i < config.jesterCount; i++) RoleId.jester,
      for (var i = 0; i < config.vigilanteCount; i++) RoleId.vigilante,
      for (var i = 0; i < config.bodyguardCount; i++) RoleId.bodyguard,
      for (var i = 0; i < config.judgeCount; i++) RoleId.judge,
    ];
    while (pool.length < trimmed.length) {
      pool.add(RoleId.villager);
    }

    final rng = Random(seed);
    pool.shuffle(rng);

    var godfatherAssigned = false;
    return List<Player>.generate(trimmed.length, (i) {
      final role = pool[i];
      final isGodfather = role == RoleId.mafia && !godfatherAssigned;
      if (isGodfather) godfatherAssigned = true;
      return Player(
        id: 'p_${i + 1}',
        name: trimmed[i],
        seatIndex: i,
        role: role,
        vigilanteAmmo: role.info.initialAmmo,
        isGodfather: isGodfather,
      );
    });
  }
}
