import 'dart:math';

import '../models/game_config.dart';
import '../models/game_event.dart';
import '../models/night_action.dart';
import '../models/night_result.dart';
import '../models/player.dart';
import '../models/role.dart';

class NightResolutionOutput {
  const NightResolutionOutput({
    required this.updatedPlayers,
    required this.result,
    required this.newEvents,
  });

  final List<Player> updatedPlayers;
  final NightResult result;
  final List<GameEvent> newEvents;
}

class NightResolver {
  static const List<String> _peacefulLines = [
    'Rain drummed against the shutters. Dawn broke without a single shot.',
    'The city held its breath until morning — everyone woke up intact.',
    'Shadows moved through the alleyways, yet nobody fell before sunrise.',
  ];

  static const List<String> _deathLines = [
    'Sirens wailed in the distance before the streetlights went cold.',
    'A chalk outline greeted the town under a pale morning fog.',
    'When dawn peeled back the darkness, one chair stood empty.',
  ];

  static String? resolveMafiaConsensus({
    required List<NightAction> actions,
    required List<Player> players,
    required GameConfig config,
    required int seed,
  }) {
    final counts = <String, int>{};
    String? godfatherPick;
    for (final action in actions) {
      if (action.type != NightActionType.mafiaKill) continue;
      final target = action.targetId;
      if (target == null) continue;
      final matches = players.where((p) => p.id == action.actorId);
      if (matches.isEmpty) continue;
      final actor = matches.first;
      if (!actor.isAlive || actor.team != Team.mafia) continue;
      counts[target] = (counts[target] ?? 0) + 1;
      if (actor.isGodfather) godfatherPick = target;
    }

    if (counts.isEmpty) return null;
    final maxVotes = counts.values.reduce(max);
    final tied = counts.entries
        .where((e) => e.value == maxVotes)
        .map((e) => e.key)
        .toList()
      ..sort();

    if (tied.length == 1) return tied.first;

    switch (config.mafiaTieBreaker) {
      case MafiaTieBreaker.godfather:
        if (godfatherPick != null && tied.contains(godfatherPick)) {
          return godfatherPick;
        }
        final rng = Random(seed);
        return tied[rng.nextInt(tied.length)];
      case MafiaTieBreaker.noKill:
        return null;
      case MafiaTieBreaker.random:
        final rng = Random(seed);
        return tied[rng.nextInt(tied.length)];
    }
  }

  static bool isPlayerMafiaForDetective({
    required Player target,
    required GameConfig config,
  }) {
    if (target.team == Team.mafia) return true;
    if (target.role == RoleId.jester && config.jesterReadsAsMafia) return true;
    return false;
  }

  static NightResolutionOutput resolve({
    required List<Player> players,
    required List<NightAction> actions,
    required GameConfig config,
    required int nightNumber,
    required int seed,
    required int eventSequenceStart,
  }) {
    final byId = <String, Player>{for (final p in players) p.id: p};
    var seq = eventSequenceStart;
    String nextEventId() => 'evt_${nightNumber}_n_${seq++}';
    final events = <GameEvent>[];

    // 1. Collect valid active protections & investigations.
    final doctorTargets = <String>{};
    final bodyguardToTarget = <String, String>{};
    String? vigilanteActorId;
    String? vigilanteTargetId;
    final detectiveReports = <DetectiveReport>[];

    for (final action in actions) {
      final actor = byId[action.actorId];
      if (actor == null || !actor.isAlive) continue;

      switch (action.type) {
        case NightActionType.doctorSave:
          final tId = action.targetId;
          if (tId == null) continue;
          final target = byId[tId];
          if (target == null || !target.isAlive) continue;
          final isRepeat = actor.lastProtectedTargetId == tId;
          final blockedSelf =
              tId == actor.id && !config.allowDoctorConsecutiveSelfSave;
          if (isRepeat && (blockedSelf || !actor.roleInfo.canConsecutiveSameTarget)) {
            continue;
          }
          doctorTargets.add(tId);
          byId[actor.id] = actor.copyWith(lastProtectedTargetId: tId);
          break;

        case NightActionType.bodyguardGuard:
          final tId = action.targetId;
          if (tId == null || tId == actor.id) continue;
          final target = byId[tId];
          if (target == null || !target.isAlive) continue;
          if (actor.lastProtectedTargetId == tId &&
              !config.allowBodyguardConsecutiveSameTarget) {
            continue;
          }
          bodyguardToTarget[actor.id] = tId;
          byId[actor.id] = actor.copyWith(lastProtectedTargetId: tId);
          break;

        case NightActionType.vigilanteShoot:
          if (actor.vigilanteAmmo <= 0) continue;
          final tId = action.targetId;
          if (tId == null || tId == actor.id) continue;
          final target = byId[tId];
          if (target == null || !target.isAlive) continue;
          vigilanteActorId = actor.id;
          vigilanteTargetId = tId;
          byId[actor.id] = actor.copyWith(vigilanteAmmo: actor.vigilanteAmmo - 1);
          break;

        case NightActionType.detectiveInvestigate:
          final tId = action.targetId;
          if (tId == null || tId == actor.id) continue;
          final target = byId[tId];
          if (target == null || !target.isAlive) continue;
          final isMafia = isPlayerMafiaForDetective(
            target: target,
            config: config,
          );
          final updatedResults = Map<String, bool>.from(
            actor.investigationResults,
          )..[tId] = isMafia;
          byId[actor.id] = actor.copyWith(investigationResults: updatedResults);
          detectiveReports.add(
            DetectiveReport(
              detectiveId: actor.id,
              targetId: tId,
              isMafia: isMafia,
              nightNumber: nightNumber,
            ),
          );
          events.add(
            GameEvent(
              id: nextEventId(),
              roundNumber: nightNumber,
              isNight: true,
              type: GameEventType.investigation,
              description:
                  '${actor.name} investigated ${target.name} (${isMafia ? 'Mafia' : 'Not Mafia'}).',
              actorId: actor.id,
              targetId: tId,
              isPublic: false,
            ),
          );
          break;

        case NightActionType.mafiaKill:
        case NightActionType.dummyWatch:
        case NightActionType.none:
          break;
      }
    }

    // 2. Collect lethal attack intents.
    final mafiaTargetId = (config.noKillNightOne && nightNumber == 1)
        ? null
        : resolveMafiaConsensus(
            actions: actions,
            players: players,
            config: config,
            seed: seed + nightNumber * 31,
          );

    // Map each lethal hit source -> targetId.
    final pendingHits = <({String source, String targetId})>[];
    if (mafiaTargetId != null && byId[mafiaTargetId]?.isAlive == true) {
      pendingHits.add((source: 'mafia', targetId: mafiaTargetId));
    }
    if (vigilanteTargetId != null && byId[vigilanteTargetId]?.isAlive == true) {
      pendingHits.add((source: 'vigilante', targetId: vigilanteTargetId));
    }

    // 3. Apply Bodyguard & Doctor according to configured protection order.
    final lethalTargetIds = <String>{};
    final savedPlayerIds = <String>{};
    final bodyguardSacrifices = <String, String>{};

    String? findBodyguardFor(String targetId) {
      final matches = bodyguardToTarget.entries
          .where((e) => e.value == targetId && e.key != targetId)
          .map((e) => e.key)
          .toList()
        ..sort();
      return matches.isEmpty ? null : matches.first;
    }

    for (final hit in pendingHits) {
      final targetId = hit.targetId;
      final canGuard = hit.source == 'mafia' || config.bodyguardInterceptsAllKills;
      final guardId = canGuard ? findBodyguardFor(targetId) : null;

      if (config.nightProtectionOrder == NightProtectionOrder.doctorFirst) {
        if (doctorTargets.contains(targetId)) {
          savedPlayerIds.add(targetId);
          continue;
        }
        if (guardId != null) {
          bodyguardSacrifices[guardId] = targetId;
          if (doctorTargets.contains(guardId)) {
            savedPlayerIds.add(guardId);
          } else {
            lethalTargetIds.add(guardId);
          }
        } else {
          lethalTargetIds.add(targetId);
        }
      } else {
        // Default: bodyguardFirst.
        if (guardId != null) {
          bodyguardSacrifices[guardId] = targetId;
          if (doctorTargets.contains(guardId)) {
            savedPlayerIds.add(guardId);
          } else {
            lethalTargetIds.add(guardId);
          }
        } else if (doctorTargets.contains(targetId)) {
          savedPlayerIds.add(targetId);
        } else {
          lethalTargetIds.add(targetId);
        }
      }
    }

    // 4. Process Vigilante guilt suicides queued from previous night.
    final vigilanteSuicideIds = <String>[];
    for (final p in players) {
      if (p.isAlive && p.vigilantePendingSuicide) {
        lethalTargetIds.add(p.id);
        vigilanteSuicideIds.add(p.id);
        byId[p.id] = byId[p.id]!.copyWith(vigilantePendingSuicide: false);
      }
    }

    // 5. Commit deaths & queue new guilt if Vigilante killed a Town member.
    final orderedKills = lethalTargetIds.toList()..sort();
    for (final deadId in orderedKills) {
      final p = byId[deadId]!;
      byId[deadId] = p.copyWith(
        isAlive: false,
        eliminatedOnRound: nightNumber,
        eliminatedAtNight: true,
      );
    }

    if (config.vigilanteGuiltEnabled &&
        vigilanteActorId != null &&
        vigilanteTargetId != null &&
        lethalTargetIds.contains(vigilanteTargetId)) {
      final shotPlayer = byId[vigilanteTargetId]!;
      final vig = byId[vigilanteActorId]!;
      if (shotPlayer.team == Team.town && vig.isAlive) {
        byId[vigilanteActorId] = vig.copyWith(vigilantePendingSuicide: true);
      }
    }

    // 6. Emit structured events for Timeline & Stats.
    for (final savedId in savedPlayerIds) {
      final p = byId[savedId]!;
      events.add(
        GameEvent(
          id: nextEventId(),
          roundNumber: nightNumber,
          isNight: true,
          type: GameEventType.nightSaved,
          description: '${p.name} was saved by the Doctor during the night.',
          targetId: savedId,
          isPublic: false,
        ),
      );
    }
    for (final entry in bodyguardSacrifices.entries) {
      final guard = byId[entry.key]!;
      final guarded = byId[entry.value]!;
      events.add(
        GameEvent(
          id: nextEventId(),
          roundNumber: nightNumber,
          isNight: true,
          type: GameEventType.bodyguardSacrifice,
          description:
              '${guard.name} (Bodyguard) stepped in to protect ${guarded.name}.',
          actorId: guard.id,
          targetId: guarded.id,
          isPublic: false,
        ),
      );
    }
    if (vigilanteActorId != null && vigilanteTargetId != null) {
      final vig = byId[vigilanteActorId]!;
      final target = byId[vigilanteTargetId]!;
      events.add(
        GameEvent(
          id: nextEventId(),
          roundNumber: nightNumber,
          isNight: true,
          type: GameEventType.vigilanteShot,
          description: '${vig.name} (Vigilante) fired at ${target.name}.',
          actorId: vig.id,
          targetId: target.id,
          isPublic: false,
        ),
      );
    }
    for (final suicideId in vigilanteSuicideIds) {
      final p = byId[suicideId]!;
      events.add(
        GameEvent(
          id: nextEventId(),
          roundNumber: nightNumber,
          isNight: true,
          type: GameEventType.vigilanteGuilt,
          description: '${p.name} succumbed to guilt over shooting a Town member.',
          targetId: suicideId,
          isPublic: true,
        ),
      );
    }
    if (orderedKills.isEmpty) {
      events.add(
        GameEvent(
          id: nextEventId(),
          roundNumber: nightNumber,
          isNight: true,
          type: GameEventType.nightPeaceful,
          description: 'Night $nightNumber passed with no eliminations.',
          isPublic: true,
        ),
      );
    } else {
      for (final deadId in orderedKills) {
        if (vigilanteSuicideIds.contains(deadId)) continue;
        final p = byId[deadId]!;
        events.add(
          GameEvent(
            id: nextEventId(),
            roundNumber: nightNumber,
            isNight: true,
            type: GameEventType.nightKill,
            description: '${p.name} was eliminated during Night $nightNumber.',
            targetId: deadId,
            isPublic: true,
          ),
        );
      }
    }

    final rng = Random(seed + nightNumber * 17);
    final lines = orderedKills.isEmpty ? _peacefulLines : _deathLines;
    final flavorLine = lines[rng.nextInt(lines.length)];

    final updatedPlayers =
        players.map((p) => byId[p.id]!).toList(growable: false);
    return NightResolutionOutput(
      updatedPlayers: updatedPlayers,
      result: NightResult(
        nightNumber: nightNumber,
        killedPlayerIds: orderedKills,
        savedPlayerIds: savedPlayerIds.toList()..sort(),
        bodyguardSacrifices: bodyguardSacrifices,
        mafiaResolvedTargetId: mafiaTargetId,
        vigilanteTargetId: vigilanteTargetId,
        detectiveReports: detectiveReports,
        vigilanteSuicideIds: vigilanteSuicideIds,
        flavorLine: flavorLine,
      ),
      newEvents: events,
    );
  }
}
