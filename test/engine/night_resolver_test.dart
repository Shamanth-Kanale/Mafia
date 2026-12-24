import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_pass_and_play/engine/night_resolver.dart';
import 'package:mafia_pass_and_play/models/game_config.dart';
import 'package:mafia_pass_and_play/models/night_action.dart';
import 'package:mafia_pass_and_play/models/player.dart';
import 'package:mafia_pass_and_play/models/role.dart';

List<Player> _basePlayers() => const [
      Player(id: 'm1', name: 'Maf1', seatIndex: 0, role: RoleId.mafia, isGodfather: true),
      Player(id: 'm2', name: 'Maf2', seatIndex: 1, role: RoleId.mafia),
      Player(id: 'doc', name: 'Doc', seatIndex: 2, role: RoleId.doctor),
      Player(id: 'bg', name: 'Guard', seatIndex: 3, role: RoleId.bodyguard),
      Player(id: 'vig', name: 'Vig', seatIndex: 4, role: RoleId.vigilante, vigilanteAmmo: 1),
      Player(id: 'det', name: 'Det', seatIndex: 5, role: RoleId.detective),
      Player(id: 'v1', name: 'Alice', seatIndex: 6, role: RoleId.villager),
      Player(id: 'j1', name: 'Jest', seatIndex: 7, role: RoleId.jester),
    ];

void main() {
  group('NightResolver Truth Table', () {
    test('Doctor saves Mafia target -> no death', () {
      final out = NightResolver.resolve(
        players: _basePlayers(),
        actions: const [
          NightAction(actorId: 'm1', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'doc', type: NightActionType.doctorSave, nightNumber: 1, targetId: 'v1'),
        ],
        config: const GameConfig(),
        nightNumber: 1,
        seed: 42,
        eventSequenceStart: 0,
      );
      expect(out.result.killedPlayerIds, isEmpty);
      expect(out.result.savedPlayerIds, contains('v1'));
    });

    test('Bodyguard guards Alice hit by Mafia -> Bodyguard dies, Alice lives', () {
      final out = NightResolver.resolve(
        players: _basePlayers(),
        actions: const [
          NightAction(actorId: 'bg', type: NightActionType.bodyguardGuard, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'm1', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'v1'),
        ],
        config: const GameConfig(),
        nightNumber: 1,
        seed: 42,
        eventSequenceStart: 0,
      );
      expect(out.result.killedPlayerIds, ['bg']);
      expect(out.updatedPlayers.firstWhere((p) => p.id == 'v1').isAlive, isTrue);
      expect(out.updatedPlayers.firstWhere((p) => p.id == 'bg').isAlive, isFalse);
    });

    test('Bodyguard guards Alice + Doctor saves Bodyguard -> no death', () {
      final out = NightResolver.resolve(
        players: _basePlayers(),
        actions: const [
          NightAction(actorId: 'bg', type: NightActionType.bodyguardGuard, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'doc', type: NightActionType.doctorSave, nightNumber: 1, targetId: 'bg'),
          NightAction(actorId: 'm1', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'v1'),
        ],
        config: const GameConfig(),
        nightNumber: 1,
        seed: 42,
        eventSequenceStart: 0,
      );
      expect(out.result.killedPlayerIds, isEmpty);
      expect(out.result.savedPlayerIds, contains('bg'));
    });

    test('bodyguardFirst: Bodyguard + Doctor both on Alice -> Bodyguard dies', () {
      final out = NightResolver.resolve(
        players: _basePlayers(),
        actions: const [
          NightAction(actorId: 'bg', type: NightActionType.bodyguardGuard, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'doc', type: NightActionType.doctorSave, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'm1', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'v1'),
        ],
        config: const GameConfig(nightProtectionOrder: NightProtectionOrder.bodyguardFirst),
        nightNumber: 1,
        seed: 42,
        eventSequenceStart: 0,
      );
      expect(out.result.killedPlayerIds, ['bg']);
    });

    test('doctorFirst: Bodyguard + Doctor both on Alice -> nobody dies', () {
      final out = NightResolver.resolve(
        players: _basePlayers(),
        actions: const [
          NightAction(actorId: 'bg', type: NightActionType.bodyguardGuard, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'doc', type: NightActionType.doctorSave, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'm1', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'v1'),
        ],
        config: const GameConfig(nightProtectionOrder: NightProtectionOrder.doctorFirst),
        nightNumber: 1,
        seed: 42,
        eventSequenceStart: 0,
      );
      expect(out.result.killedPlayerIds, isEmpty);
      expect(out.result.savedPlayerIds, contains('v1'));
    });

    test('Mafia and Vigilante both target guarded Alice -> Bodyguard dies once', () {
      final out = NightResolver.resolve(
        players: _basePlayers(),
        actions: const [
          NightAction(actorId: 'bg', type: NightActionType.bodyguardGuard, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'm1', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'vig', type: NightActionType.vigilanteShoot, nightNumber: 1, targetId: 'v1'),
        ],
        config: const GameConfig(),
        nightNumber: 1,
        seed: 42,
        eventSequenceStart: 0,
      );
      expect(out.result.killedPlayerIds, ['bg']);
      expect(out.updatedPlayers.firstWhere((p) => p.id == 'vig').vigilanteAmmo, 0);
    });

    test('Vigilante guilt triggers next-night suicide when shooting Town', () {
      final night1 = NightResolver.resolve(
        players: _basePlayers(),
        actions: const [
          NightAction(actorId: 'vig', type: NightActionType.vigilanteShoot, nightNumber: 1, targetId: 'v1'),
        ],
        config: const GameConfig(vigilanteGuiltEnabled: true),
        nightNumber: 1,
        seed: 42,
        eventSequenceStart: 0,
      );
      expect(night1.result.killedPlayerIds, ['v1']);
      expect(night1.updatedPlayers.firstWhere((p) => p.id == 'vig').vigilantePendingSuicide, isTrue);

      final night2 = NightResolver.resolve(
        players: night1.updatedPlayers,
        actions: const [],
        config: const GameConfig(vigilanteGuiltEnabled: true),
        nightNumber: 2,
        seed: 42,
        eventSequenceStart: 5,
      );
      expect(night2.result.killedPlayerIds, ['vig']);
      expect(night2.result.vigilanteSuicideIds, ['vig']);
    });

    test('Detective reads Jester as Not Mafia by default', () {
      final out = NightResolver.resolve(
        players: _basePlayers(),
        actions: const [
          NightAction(actorId: 'det', type: NightActionType.detectiveInvestigate, nightNumber: 1, targetId: 'j1'),
        ],
        config: const GameConfig(),
        nightNumber: 1,
        seed: 1,
        eventSequenceStart: 0,
      );
      expect(out.result.detectiveReports.single.isMafia, isFalse);
    });

    test('No-kill Night 1 blocks Mafia kill', () {
      final out = NightResolver.resolve(
        players: _basePlayers(),
        actions: const [
          NightAction(actorId: 'm1', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'v1'),
        ],
        config: const GameConfig(noKillNightOne: true),
        nightNumber: 1,
        seed: 1,
        eventSequenceStart: 0,
      );
      expect(out.result.killedPlayerIds, isEmpty);
    });
  });

  group('Multi-Mafia Consensus', () {
    test('Godfather breaks tie when configured', () {
      final target = NightResolver.resolveMafiaConsensus(
        actions: const [
          NightAction(actorId: 'm1', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'm2', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'det'),
        ],
        players: _basePlayers(),
        config: const GameConfig(mafiaTieBreaker: MafiaTieBreaker.godfather),
        seed: 9,
      );
      expect(target, 'v1');
    });

    test('No kill on tie returns null', () {
      final target = NightResolver.resolveMafiaConsensus(
        actions: const [
          NightAction(actorId: 'm1', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'v1'),
          NightAction(actorId: 'm2', type: NightActionType.mafiaKill, nightNumber: 1, targetId: 'det'),
        ],
        players: _basePlayers(),
        config: const GameConfig(mafiaTieBreaker: MafiaTieBreaker.noKill),
        seed: 9,
      );
      expect(target, isNull);
    });
  });
}
