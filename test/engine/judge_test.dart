import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_pass_and_play/engine/game_engine.dart';
import 'package:mafia_pass_and_play/models/game_config.dart';
import 'package:mafia_pass_and_play/models/game_event.dart';
import 'package:mafia_pass_and_play/models/game_state.dart';
import 'package:mafia_pass_and_play/models/player.dart';
import 'package:mafia_pass_and_play/models/role.dart';

GameState _dayEliminationState({
  GameMode mode = GameMode.passAndPlay,
  bool judgeUsed = false,
  int mafiaCount = 2,
  bool includeJester = false,
}) {
  final players = <Player>[
    const Player(id: 'j', name: 'JudgeAnn', seatIndex: 0, role: RoleId.judge),
    const Player(id: 'm1', name: 'MafOne', seatIndex: 1, role: RoleId.mafia),
    if (mafiaCount >= 2)
      const Player(id: 'm2', name: 'MafTwo', seatIndex: 2, role: RoleId.mafia),
    const Player(id: 'v1', name: 'Alice', seatIndex: 3, role: RoleId.villager),
    const Player(id: 'v2', name: 'Bob', seatIndex: 4, role: RoleId.villager),
    if (includeJester)
      const Player(id: 'jest', name: 'Jest', seatIndex: 5, role: RoleId.jester),
    const Player(
      id: 'dead',
      name: 'VotedOut',
      seatIndex: 6,
      role: RoleId.villager,
      isAlive: false,
      isEliminatedByVote: true,
      eliminatedOnRound: 1,
    ),
  ];
  final adjusted = judgeUsed
      ? players
          .map((p) => p.id == 'j' ? p.copyWith(judgeAbilityUsed: true) : p)
          .toList()
      : players;

  return GameState(
    matchId: 'm_judge',
    phase: GamePhase.eliminationResult,
    roundNumber: 1,
    config: GameConfig(mode: mode, judgeCount: 1, mafiaCount: mafiaCount),
    players: adjusted,
    voting: const VotingState(lastEliminatedPlayerId: 'dead'),
  );
}

void main() {
  group('Judge Role', () {
    test('Pass & Play enters neutral judgeHandoff loop after Day elimination', () {
      final afterVote = GameEngine.proceedFromEliminationResult(
        _dayEliminationState(),
        100,
      );
      expect(afterVote.phase, GamePhase.judgeHandoff);
      expect(afterVote.activeTurnIndex, 0);
    });

    test('Pass & Play buffers Judge choice and resolves ONLY after all living players finish', () {
      var s = GameEngine.proceedFromEliminationResult(_dayEliminationState(), 100);
      final living = s.livingPlayers;

      // Seat 0 is JudgeAnn — chooses Mafia m1.
      s = GameEngine.unlockJudgeTurn(s, 101);
      s = GameEngine.submitPassAndPlayJudgeChoice(
        state: s,
        actorId: 'j',
        targetId: 'm1',
        nowMs: 102,
      );
      // Must NOT resolve early (would leak who acted!).
      expect(s.phase, GamePhase.judgeHandoff);
      expect(s.playerById('m1')!.isAlive, isTrue);

      // Remaining living players complete dummy turns.
      for (var i = 1; i < living.length; i++) {
        s = GameEngine.unlockJudgeTurn(s, 110 + i);
        s = GameEngine.submitPassAndPlayJudgeChoice(
          state: s,
          actorId: living[i].id,
          targetId: 'v1', // ignored for non-Judge
          nowMs: 120 + i,
        );
      }

      expect(s.phase, GamePhase.judgeResult);
      expect(s.judge.wasCorrect, isTrue);
      expect(s.playerById('m1')!.isAlive, isFalse);
      expect(s.playerById('j')!.isAlive, isTrue);
      expect(s.playerById('j')!.judgeAbilityUsed, isTrue);
      // Judge identity must NOT appear in public event description.
      final evt = s.events.last;
      expect(evt.type, GameEventType.judgeExecuted);
      expect(evt.description, isNot(contains('JudgeAnn')));
      expect(evt.description, contains('MafOne'));
    });

    test('Wrong verdict on Villager eliminates the Judge and keeps target alive', () {
      final s0 = GameEngine.proceedFromEliminationResult(
        _dayEliminationState(mode: GameMode.moderator),
        100,
      );
      expect(s0.phase, GamePhase.judgeTurn);

      final s1 = GameEngine.submitModeratorJudgeChoice(
        state: s0,
        judgeId: 'j',
        targetId: 'v1',
        nowMs: 101,
      );
      expect(s1.phase, GamePhase.judgeResult);
      expect(s1.judge.wasCorrect, isFalse);
      expect(s1.playerById('v1')!.isAlive, isTrue);
      expect(s1.playerById('j')!.isAlive, isFalse);
      expect(s1.playerById('j')!.judgeAbilityUsed, isTrue);
      expect(s1.events.last.type, GameEventType.judgeBackfired);
    });

    test('Wrong verdict on Jester eliminates the Judge and does NOT give Jester a win', () {
      final s0 = GameEngine.proceedFromEliminationResult(
        _dayEliminationState(mode: GameMode.moderator, includeJester: true),
        100,
      );
      final s1 = GameEngine.submitModeratorJudgeChoice(
        state: s0,
        judgeId: 'j',
        targetId: 'jest',
        nowMs: 101,
      );
      expect(s1.judge.wasCorrect, isFalse);
      expect(s1.playerById('j')!.isAlive, isFalse);
      expect(s1.playerById('jest')!.isAlive, isTrue);

      final s2 = GameEngine.proceedFromJudgeResult(s1, 102);
      expect(s2.jesterHasWon, isFalse);
      expect(s2.winningFactions, isNot(contains(WinningFaction.jester)));
    });

    test('Take No Action keeps Judge ability available for future days', () {
      final s0 = GameEngine.proceedFromEliminationResult(
        _dayEliminationState(mode: GameMode.moderator),
        100,
      );
      final s1 = GameEngine.submitModeratorJudgeChoice(
        state: s0,
        judgeId: 'j',
        targetId: null,
        nowMs: 101,
      );
      expect(s1.phase, GamePhase.nightModerator);
      expect(s1.roundNumber, 2);
      expect(s1.playerById('j')!.judgeAbilityUsed, isFalse);
    });

    test('Once Judge ability is used, subsequent days skip Judge phase', () {
      final afterVote = GameEngine.proceedFromEliminationResult(
        _dayEliminationState(judgeUsed: true),
        100,
      );
      expect(afterVote.phase, GamePhase.nightPassHandoff);
      expect(afterVote.roundNumber, 2);
    });

    test('Eliminating last Mafia via Judge triggers Town Victory', () {
      final s0 = GameEngine.proceedFromEliminationResult(
        _dayEliminationState(mode: GameMode.moderator, mafiaCount: 1),
        100,
      );
      final s1 = GameEngine.submitModeratorJudgeChoice(
        state: s0,
        judgeId: 'j',
        targetId: 'm1',
        nowMs: 101,
      );
      final s2 = GameEngine.proceedFromJudgeResult(s1, 102);
      expect(s2.phase, GamePhase.victory);
      expect(s2.winningFactions, [WinningFaction.town]);
    });

    test('Judge JSON round-trip preserves judgeAbilityUsed and judge state', () {
      final s0 = GameEngine.proceedFromEliminationResult(
        _dayEliminationState(mode: GameMode.moderator),
        100,
      );
      final s1 = GameEngine.submitModeratorJudgeChoice(
        state: s0,
        judgeId: 'j',
        targetId: 'm1',
        nowMs: 101,
      );
      final restored = GameState.fromJson(
        jsonDecode(jsonEncode(s1.toJson())) as Map<String, dynamic>,
      );
      expect(restored.playerById('j')!.judgeAbilityUsed, isTrue);
      expect(restored.judge.wasCorrect, isTrue);
      expect(restored.judge.eliminatedPlayerId, 'm1');
    });
  });
}
