import 'dart:math';

import '../models/game_config.dart';
import '../models/game_event.dart';
import '../models/game_state.dart';
import '../models/night_action.dart';
import '../models/player.dart';
import '../models/role.dart';
import 'night_resolver.dart';
import 'role_distributor.dart';
import 'win_checker.dart';

class GameEngine {
  static GameState startMatch({
    required List<String> playerNames,
    required GameConfig config,
    required int nowMs,
    int? seed,
  }) {
    final effectiveSeed = seed ?? nowMs;
    final players = RoleDistributor.assignRoles(
      playerNames: playerNames,
      config: config,
      seed: effectiveSeed,
    );
    return GameState(
      matchId: 'match_$nowMs',
      phase: GamePhase.roleDealHandoff,
      roundNumber: 1,
      config: config,
      players: players,
      activeTurnIndex: 0,
      events: [
        GameEvent(
          id: 'evt_start',
          roundNumber: 1,
          isNight: false,
          type: GameEventType.gameStarted,
          description:
              'Match started with ${players.length} players (${config.mode == GameMode.passAndPlay ? 'Pass & Play' : 'Moderator'}).',
          isPublic: true,
        ),
      ],
      updatedAtMs: nowMs,
      randomSeed: effectiveSeed,
    );
  }

  static GameState revealCurrentRole(GameState state, int nowMs) {
    if (state.phase != GamePhase.roleDealHandoff) return state;
    return state.copyWith(phase: GamePhase.roleReveal, updatedAtMs: nowMs);
  }

  static GameState confirmRoleViewed(GameState state, int nowMs) {
    if (state.phase != GamePhase.roleReveal) return state;
    final idx = state.activeTurnIndex;
    final updatedPlayers = List<Player>.from(state.players);
    updatedPlayers[idx] = updatedPlayers[idx].copyWith(hasViewedRole: true);

    if (idx + 1 < updatedPlayers.length) {
      return state.copyWith(
        players: updatedPlayers,
        activeTurnIndex: idx + 1,
        phase: GamePhase.roleDealHandoff,
        updatedAtMs: nowMs,
      );
    }

    final nextPhase = state.config.mode == GameMode.passAndPlay
        ? GamePhase.nightPassHandoff
        : GamePhase.nightModerator;
    return state.copyWith(
      players: updatedPlayers,
      activeTurnIndex: 0,
      pendingNightActions: const [],
      phase: nextPhase,
      updatedAtMs: nowMs,
    );
  }

  static GameState unlockNightPassTurn(GameState state, int nowMs) {
    if (state.phase != GamePhase.nightPassHandoff) return state;
    return state.copyWith(phase: GamePhase.nightPassTurn, updatedAtMs: nowMs);
  }

  static NightActionType actionTypeForPlayer(
    Player player,
    GameConfig config,
    int roundNumber,
  ) {
    switch (player.role) {
      case RoleId.mafia:
        if (config.noKillNightOne && roundNumber == 1) {
          return NightActionType.dummyWatch;
        }
        return NightActionType.mafiaKill;
      case RoleId.doctor:
        return NightActionType.doctorSave;
      case RoleId.detective:
        return NightActionType.detectiveInvestigate;
      case RoleId.vigilante:
        return player.vigilanteAmmo > 0
            ? NightActionType.vigilanteShoot
            : NightActionType.dummyWatch;
      case RoleId.bodyguard:
        return NightActionType.bodyguardGuard;
      case RoleId.villager:
      case RoleId.jester:
      case RoleId.judge:
        return NightActionType.dummyWatch;
    }
  }

  /// Returns selectable targets for the given player, respecting dead players,
  /// self-target rules, consecutive-night cooldowns, and prior investigations.
  /// For dummy turns, returns all living non-self players so UI looks identical.
  static List<Player> getAvailableTargets(GameState state, Player actor) {
    final living = state.livingPlayers;
    final actionType = actionTypeForPlayer(actor, state.config, state.roundNumber);

    switch (actionType) {
      case NightActionType.dummyWatch:
      case NightActionType.none:
        return living.where((p) => p.id != actor.id).toList(growable: false);
      case NightActionType.mafiaKill:
        return living.where((p) => p.team != Team.mafia).toList(growable: false);
      case NightActionType.doctorSave:
        return living.where((p) {
          if (actor.lastProtectedTargetId == p.id) {
            if (p.id == actor.id &&
                !state.config.allowDoctorConsecutiveSelfSave) {
              return false;
            }
            if (!actor.roleInfo.canConsecutiveSameTarget) return false;
          }
          return true;
        }).toList(growable: false);
      case NightActionType.bodyguardGuard:
        return living.where((p) {
          if (p.id == actor.id) return false;
          if (!state.config.allowBodyguardConsecutiveSameTarget &&
              actor.lastProtectedTargetId == p.id) {
            return false;
          }
          return true;
        }).toList(growable: false);
      case NightActionType.detectiveInvestigate:
        return living.where((p) {
          if (p.id == actor.id) return false;
          if (actor.investigationResults.containsKey(p.id)) return false;
          return true;
        }).toList(growable: false);
      case NightActionType.vigilanteShoot:
        return living.where((p) => p.id != actor.id).toList(growable: false);
    }
  }

  /// Returns live target picks already submitted this night by Mafia teammates.
  static Map<String, String?> getMafiaLiveVotes(GameState state) {
    final votes = <String, String?>{};
    for (final a in state.pendingNightActions) {
      if (a.type == NightActionType.mafiaKill) {
        votes[a.actorId] = a.targetId;
      }
    }
    return votes;
  }

  static GameState submitPassAndPlayNightAction({
    required GameState state,
    required NightAction action,
    required int nowMs,
  }) {
    final updatedActions = List<NightAction>.from(state.pendingNightActions)
      ..removeWhere((a) => a.actorId == action.actorId)
      ..add(action);

    final living = state.livingPlayers;
    if (state.activeTurnIndex + 1 < living.length) {
      return state.copyWith(
        pendingNightActions: updatedActions,
        activeTurnIndex: state.activeTurnIndex + 1,
        phase: GamePhase.nightPassHandoff,
        updatedAtMs: nowMs,
      );
    }

    return _resolveNightAndAdvance(
      state.copyWith(pendingNightActions: updatedActions),
      nowMs,
    );
  }

  static GameState submitModeratorNightActions({
    required GameState state,
    required List<NightAction> actions,
    required int nowMs,
  }) {
    return _resolveNightAndAdvance(
      state.copyWith(pendingNightActions: actions),
      nowMs,
    );
  }

  static GameState _resolveNightAndAdvance(GameState state, int nowMs) {
    final resolved = NightResolver.resolve(
      players: state.players,
      actions: state.pendingNightActions,
      config: state.config,
      nightNumber: state.roundNumber,
      seed: state.randomSeed,
      eventSequenceStart: state.events.length,
    );

    final nextEvents = [...state.events, ...resolved.newEvents];
    return state.copyWith(
      players: resolved.updatedPlayers,
      lastNightResult: resolved.result,
      pendingNightActions: const [],
      events: nextEvents,
      activeTurnIndex: 0,
      phase: GamePhase.daySummary,
      updatedAtMs: nowMs,
    );
  }

  static GameState proceedFromDaySummary(GameState state, int nowMs) {
    if (state.phase != GamePhase.daySummary) return state;
    final win = WinChecker.evaluate(
      players: state.players,
      config: state.config,
      jesterAlreadyWon: state.jesterHasWon,
    );
    if (win.hasEnded) {
      return _finishMatch(state, win, nowMs);
    }

    final totalMs = state.config.discussionSeconds * 1000;
    return state.copyWith(
      phase: GamePhase.discussion,
      timer: TimerState(
        phaseEndsAtMs: nowMs + totalMs,
        remainingWhenPausedMs: totalMs,
        totalDurationMs: totalMs,
        isRunning: true,
      ),
      updatedAtMs: nowMs,
    );
  }

  static GameState toggleDiscussionTimer(GameState state, int nowMs) {
    final timer = state.timer;
    if (timer.isRunning) {
      final remaining = timer.remainingMsNow(nowMs);
      return state.copyWith(
        timer: timer.copyWith(
          isRunning: false,
          remainingWhenPausedMs: remaining,
          clearPhaseEndsAt: true,
        ),
        updatedAtMs: nowMs,
      );
    }
    final remaining = timer.remainingWhenPausedMs ?? timer.totalDurationMs;
    return state.copyWith(
      timer: timer.copyWith(
        isRunning: true,
        phaseEndsAtMs: nowMs + remaining,
      ),
      updatedAtMs: nowMs,
    );
  }

  static GameState extendDiscussionTimer(
    GameState state,
    int extraSeconds,
    int nowMs,
  ) {
    final timer = state.timer;
    final extraMs = extraSeconds * 1000;
    final newTotal = timer.totalDurationMs + extraMs;
    if (timer.isRunning) {
      final newEnds = max(nowMs, timer.phaseEndsAtMs ?? nowMs) + extraMs;
      return state.copyWith(
        timer: timer.copyWith(
          phaseEndsAtMs: newEnds,
          totalDurationMs: newTotal,
        ),
        updatedAtMs: nowMs,
      );
    }
    final remaining = (timer.remainingWhenPausedMs ?? 0) + extraMs;
    return state.copyWith(
      timer: timer.copyWith(
        remainingWhenPausedMs: remaining,
        totalDurationMs: newTotal,
      ),
      updatedAtMs: nowMs,
    );
  }

  static GameState enterVoting(GameState state, int nowMs) {
    if (state.config.dayOneNoLynch && state.roundNumber == 1) {
      return state.copyWith(
        phase: GamePhase.eliminationResult,
        voting: const VotingState(lastOutcomeWasSkip: true),
        events: [
          ...state.events,
          GameEvent(
            id: 'evt_day1_nolynch_${state.events.length}',
            roundNumber: state.roundNumber,
            isNight: false,
            type: GameEventType.daySkip,
            description: 'Day 1 No-Lynch rule active — nobody was voted out.',
            isPublic: true,
          ),
        ],
        timer: const TimerState(),
        updatedAtMs: nowMs,
      );
    }

    final totalMs = state.config.votingSeconds * 1000;
    return state.copyWith(
      phase: GamePhase.voting,
      voting: const VotingState(),
      activeTurnIndex: 0,
      timer: TimerState(
        phaseEndsAtMs: nowMs + totalMs,
        remainingWhenPausedMs: totalMs,
        totalDurationMs: totalMs,
        isRunning: true,
      ),
      updatedAtMs: nowMs,
    );
  }

  static GameState submitOpenVoteTally({
    required GameState state,
    required Map<String, int> tallies,
    required int skipVotes,
    required int nowMs,
  }) {
    return _resolveVotes(
      state: state,
      tallies: tallies,
      skipVotes: skipVotes,
      nowMs: nowMs,
    );
  }

  static GameState submitSecretBallot({
    required GameState state,
    required String voterId,
    required String? targetId,
    required int nowMs,
  }) {
    final updatedBallots = Map<String, String?>.from(state.voting.secretBallots)
      ..[voterId] = targetId;
    final living = state.livingPlayers;
    final nextIndex = state.voting.secretVoterIndex + 1;

    if (nextIndex < living.length) {
      return state.copyWith(
        voting: state.voting.copyWith(
          secretBallots: updatedBallots,
          secretVoterIndex: nextIndex,
        ),
        activeTurnIndex: nextIndex,
        updatedAtMs: nowMs,
      );
    }

    final tallies = <String, int>{};
    var skipVotes = 0;
    for (final pick in updatedBallots.values) {
      if (pick == null) {
        skipVotes++;
      } else {
        tallies[pick] = (tallies[pick] ?? 0) + 1;
      }
    }
    return _resolveVotes(
      state: state.copyWith(
        voting: state.voting.copyWith(secretBallots: updatedBallots),
      ),
      tallies: tallies,
      skipVotes: skipVotes,
      nowMs: nowMs,
    );
  }

  static GameState _resolveVotes({
    required GameState state,
    required Map<String, int> tallies,
    required int skipVotes,
    required int nowMs,
  }) {
    final nonZero = tallies.entries.where((e) => e.value > 0).toList();
    var highestPlayerVote = 0;
    for (final e in nonZero) {
      if (e.value > highestPlayerVote) highestPlayerVote = e.value;
    }

    // Strict plurality skip OR zero player votes -> no elimination.
    if (highestPlayerVote == 0 ||
        (state.config.skipVoteEnabled && skipVotes > highestPlayerVote)) {
      return state.copyWith(
        phase: GamePhase.eliminationResult,
        voting: state.voting.copyWith(
          tallies: tallies,
          skipVotes: skipVotes,
          clearLastEliminated: true,
          lastOutcomeWasSkip: true,
          lastOutcomeWasTie: false,
          isRunoff: false,
        ),
        events: [
          ...state.events,
          GameEvent(
            id: 'evt_skip_${state.events.length}',
            roundNumber: state.roundNumber,
            isNight: false,
            type: GameEventType.daySkip,
            description: 'The town voted to skip elimination on Day ${state.roundNumber}.',
            isPublic: true,
          ),
        ],
        timer: const TimerState(),
        updatedAtMs: nowMs,
      );
    }

    final tiedIds = nonZero
        .where((e) => e.value == highestPlayerVote)
        .map((e) => e.key)
        .toList()
      ..sort();

    // Tie check (including tie between skipVotes and top player).
    final tiedWithSkip =
        state.config.skipVoteEnabled && skipVotes == highestPlayerVote;
    if (tiedIds.length > 1 || tiedWithSkip) {
      if (state.config.dayTieRule == DayTieRule.runoffRevote &&
          !state.voting.isRunoff &&
          tiedIds.length > 1) {
        return state.copyWith(
          phase: GamePhase.revote,
          voting: VotingState(
            tallies: const {},
            skipVotes: 0,
            secretBallots: const {},
            secretVoterIndex: 0,
            runoffCandidateIds: tiedIds,
            isRunoff: true,
          ),
          activeTurnIndex: 0,
          updatedAtMs: nowMs,
        );
      }
      return state.copyWith(
        phase: GamePhase.eliminationResult,
        voting: state.voting.copyWith(
          tallies: tallies,
          skipVotes: skipVotes,
          clearLastEliminated: true,
          lastOutcomeWasSkip: false,
          lastOutcomeWasTie: true,
          isRunoff: false,
        ),
        events: [
          ...state.events,
          GameEvent(
            id: 'evt_tie_${state.events.length}',
            roundNumber: state.roundNumber,
            isNight: false,
            type: GameEventType.dayTieNoKill,
            description: 'Voting ended in a tie — nobody was eliminated.',
            isPublic: true,
          ),
        ],
        timer: const TimerState(),
        updatedAtMs: nowMs,
      );
    }

    // Single player eliminated.
    final eliminatedId = tiedIds.first;
    final eliminated = state.playerById(eliminatedId)!;
    final updatedPlayers = state.players.map((p) {
      if (p.id != eliminatedId) return p;
      return p.copyWith(
        isAlive: false,
        isEliminatedByVote: true,
        eliminatedOnRound: state.roundNumber,
        eliminatedAtNight: false,
      );
    }).toList(growable: false);

    final newEvents = [
      ...state.events,
      GameEvent(
        id: 'evt_elim_${state.events.length}',
        roundNumber: state.roundNumber,
        isNight: false,
        type: GameEventType.dayElimination,
        description:
            '${eliminated.name} was voted out on Day ${state.roundNumber}.',
        targetId: eliminatedId,
        isPublic: true,
      ),
    ];

    final win = WinChecker.evaluate(
      players: updatedPlayers,
      config: state.config,
      jesterAlreadyWon: state.jesterHasWon,
      dayEliminatedPlayerId: eliminatedId,
    );
    final nextEvents = win.jesterJustWon
        ? [
            ...newEvents,
            GameEvent(
              id: 'evt_jester_${newEvents.length}',
              roundNumber: state.roundNumber,
              isNight: false,
              type: GameEventType.jesterWon,
              description:
                  '${eliminated.name} (Jester) tricked the town and claimed victory!',
              targetId: eliminatedId,
              isPublic: true,
            ),
          ]
        : newEvents;

    final lastWordsMs =
        state.config.lastWordsEnabled ? state.config.lastWordsSeconds * 1000 : 0;

    return state.copyWith(
      players: updatedPlayers,
      jesterHasWon: state.jesterHasWon || win.jesterJustWon,
      phase: GamePhase.eliminationResult,
      voting: state.voting.copyWith(
        tallies: tallies,
        skipVotes: skipVotes,
        lastEliminatedPlayerId: eliminatedId,
        lastOutcomeWasSkip: false,
        lastOutcomeWasTie: false,
        isRunoff: false,
      ),
      events: nextEvents,
      timer: lastWordsMs > 0
          ? TimerState(
              phaseEndsAtMs: nowMs + lastWordsMs,
              remainingWhenPausedMs: lastWordsMs,
              totalDurationMs: lastWordsMs,
              isRunning: true,
            )
          : const TimerState(),
      updatedAtMs: nowMs,
    );
  }

  static bool hasActiveUnusedJudge(GameState state) {
    return state.livingPlayers.any(
      (p) => p.role == RoleId.judge && !p.judgeAbilityUsed,
    );
  }

  static Player? activeUnusedJudge(GameState state) {
    for (final p in state.livingPlayers) {
      if (p.role == RoleId.judge && !p.judgeAbilityUsed) return p;
    }
    return null;
  }

  static GameState proceedFromEliminationResult(GameState state, int nowMs) {
    final win = WinChecker.evaluate(
      players: state.players,
      config: state.config,
      jesterAlreadyWon: state.jesterHasWon,
      dayEliminatedPlayerId: state.voting.lastEliminatedPlayerId,
    );
    if (win.hasEnded) {
      return _finishMatch(state, win, nowMs);
    }

    final skippedDayOneNoLynch =
        state.config.dayOneNoLynch && state.roundNumber == 1;
    if (!skippedDayOneNoLynch &&
        hasActiveUnusedJudge(state) &&
        state.livingPlayers.length >= 2) {
      final judgePhase = state.config.mode == GameMode.passAndPlay
          ? GamePhase.judgeHandoff
          : GamePhase.judgeTurn;
      return state.copyWith(
        phase: judgePhase,
        activeTurnIndex: 0,
        judge: const JudgeState(),
        timer: const TimerState(),
        updatedAtMs: nowMs,
      );
    }

    return _advanceToNextNight(state, nowMs);
  }

  static GameState unlockJudgeTurn(GameState state, int nowMs) {
    if (state.phase != GamePhase.judgeHandoff) return state;
    return state.copyWith(phase: GamePhase.judgeTurn, updatedAtMs: nowMs);
  }

  /// Pass & Play anti-leak judge loop: iterates all living players in seating
  /// order, buffers the Judge's pick (if any), and resolves ONLY after every
  /// living player completes the check so observers cannot tell who acted.
  static GameState submitPassAndPlayJudgeChoice({
    required GameState state,
    required String actorId,
    required String? targetId,
    required int nowMs,
  }) {
    final actor = state.playerById(actorId);
    final isUnusedJudge =
        actor != null && actor.isAlive && actor.role == RoleId.judge && !actor.judgeAbilityUsed;
    var nextJudge = state.judge;
    if (isUnusedJudge && targetId != null && targetId != actorId) {
      final target = state.playerById(targetId);
      if (target != null && target.isAlive) {
        nextJudge = JudgeState(
          pendingJudgeId: actorId,
          pendingTargetId: targetId,
        );
      }
    }

    final living = state.livingPlayers;
    if (state.activeTurnIndex + 1 < living.length) {
      return state.copyWith(
        judge: nextJudge,
        activeTurnIndex: state.activeTurnIndex + 1,
        phase: GamePhase.judgeHandoff,
        updatedAtMs: nowMs,
      );
    }

    if (nextJudge.pendingJudgeId != null && nextJudge.pendingTargetId != null) {
      return _resolveJudgeVerdict(
        state: state,
        judgeId: nextJudge.pendingJudgeId!,
        targetId: nextJudge.pendingTargetId!,
        nowMs: nowMs,
      );
    }

    return _advanceToNextNight(state.copyWith(judge: const JudgeState()), nowMs);
  }

  static GameState submitModeratorJudgeChoice({
    required GameState state,
    required String judgeId,
    required String? targetId,
    required int nowMs,
  }) {
    final judge = state.playerById(judgeId);
    if (judge == null ||
        !judge.isAlive ||
        judge.role != RoleId.judge ||
        judge.judgeAbilityUsed ||
        targetId == null ||
        targetId == judgeId) {
      return _advanceToNextNight(state.copyWith(judge: const JudgeState()), nowMs);
    }
    final target = state.playerById(targetId);
    if (target == null || !target.isAlive) {
      return _advanceToNextNight(state.copyWith(judge: const JudgeState()), nowMs);
    }
    return _resolveJudgeVerdict(
      state: state,
      judgeId: judgeId,
      targetId: targetId,
      nowMs: nowMs,
    );
  }

  static GameState _resolveJudgeVerdict({
    required GameState state,
    required String judgeId,
    required String targetId,
    required int nowMs,
  }) {
    final judge = state.playerById(judgeId)!;
    final target = state.playerById(targetId)!;
    final isCorrect = target.team == Team.mafia;
    final eliminatedId = isCorrect ? target.id : judge.id;

    final updatedPlayers = state.players.map((p) {
      if (p.id == judge.id) {
        return p.copyWith(
          judgeAbilityUsed: true,
          isAlive: isCorrect ? p.isAlive : false,
          eliminatedOnRound: isCorrect ? p.eliminatedOnRound : state.roundNumber,
          eliminatedAtNight: isCorrect ? p.eliminatedAtNight : false,
        );
      }
      if (isCorrect && p.id == target.id) {
        return p.copyWith(
          isAlive: false,
          eliminatedOnRound: state.roundNumber,
          eliminatedAtNight: false,
        );
      }
      return p;
    }).toList(growable: false);

    final event = isCorrect
        ? GameEvent(
            id: 'evt_judge_${state.events.length}',
            roundNumber: state.roundNumber,
            isNight: false,
            type: GameEventType.judgeExecuted,
            description:
                'The Judge passed judgment and eliminated ${target.name}. The Judge\'s identity remains secret.',
            targetId: target.id,
            isPublic: true,
          )
        : GameEvent(
            id: 'evt_judge_${state.events.length}',
            roundNumber: state.roundNumber,
            isNight: false,
            type: GameEventType.judgeBackfired,
            description:
                'The Judge passed judgment on ${target.name} and was wrong — ${judge.name} (Judge) was eliminated instead.',
            actorId: judge.id,
            targetId: target.id,
            isPublic: true,
          );

    return state.copyWith(
      players: updatedPlayers,
      phase: GamePhase.judgeResult,
      activeTurnIndex: 0,
      judge: JudgeState(
        didAct: true,
        wasCorrect: isCorrect,
        eliminatedPlayerId: eliminatedId,
        chosenTargetId: target.id,
      ),
      events: [...state.events, event],
      updatedAtMs: nowMs,
    );
  }

  static GameState proceedFromJudgeResult(GameState state, int nowMs) {
    final win = WinChecker.evaluate(
      players: state.players,
      config: state.config,
      jesterAlreadyWon: state.jesterHasWon,
    );
    if (win.hasEnded) {
      return _finishMatch(state, win, nowMs);
    }
    return _advanceToNextNight(state.copyWith(judge: const JudgeState()), nowMs);
  }

  static GameState _advanceToNextNight(GameState state, int nowMs) {
    final nextPhase = state.config.mode == GameMode.passAndPlay
        ? GamePhase.nightPassHandoff
        : GamePhase.nightModerator;
    return state.copyWith(
      phase: nextPhase,
      roundNumber: state.roundNumber + 1,
      activeTurnIndex: 0,
      pendingNightActions: const [],
      voting: const VotingState(),
      judge: const JudgeState(),
      timer: const TimerState(),
      updatedAtMs: nowMs,
    );
  }

  static GameState removePlayerMidGame(
    GameState state,
    String playerId,
    int nowMs,
  ) {
    final target = state.playerById(playerId);
    if (target == null || !target.isAlive) return state;

    final updatedPlayers = state.players.map((p) {
      if (p.id != playerId) return p;
      return p.copyWith(
        isAlive: false,
        isRemovedMidGame: true,
        eliminatedOnRound: state.roundNumber,
      );
    }).toList(growable: false);

    final updatedState = state.copyWith(
      players: updatedPlayers,
      pendingNightActions: state.pendingNightActions
          .where((a) => a.actorId != playerId)
          .toList(),
      events: [
        ...state.events,
        GameEvent(
          id: 'evt_rem_${state.events.length}',
          roundNumber: state.roundNumber,
          isNight: false,
          type: GameEventType.playerRemoved,
          description: '${target.name} left the match.',
          targetId: playerId,
          isPublic: true,
        ),
      ],
      activeTurnIndex: 0,
      updatedAtMs: nowMs,
    );

    final win = WinChecker.evaluate(
      players: updatedPlayers,
      config: state.config,
      jesterAlreadyWon: state.jesterHasWon,
    );
    if (win.hasEnded) {
      return _finishMatch(updatedState, win, nowMs);
    }
    return updatedState;
  }

  static GameState _finishMatch(
    GameState state,
    WinCheckResult win,
    int nowMs,
  ) {
    final names = win.winningFactions.map((w) => w.name.toUpperCase()).join(' & ');
    return state.copyWith(
      phase: GamePhase.victory,
      winningFactions: win.winningFactions,
      jesterHasWon: state.jesterHasWon || win.jesterJustWon,
      events: [
        ...state.events,
        GameEvent(
          id: 'evt_end_${state.events.length}',
          roundNumber: state.roundNumber,
          isNight: false,
          type: GameEventType.gameEnded,
          description: 'Match ended — Winners: $names.',
          isPublic: true,
        ),
      ],
      timer: const TimerState(),
      updatedAtMs: nowMs,
    );
  }
}
