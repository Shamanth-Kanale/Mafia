import 'game_config.dart';
import 'game_event.dart';
import 'night_action.dart';
import 'night_result.dart';
import 'player.dart';

const int kGameStateSchemaVersion = 1;

enum GamePhase {
  setup,
  roleDealHandoff,
  roleReveal,
  nightPassHandoff,
  nightPassTurn,
  nightModerator,
  daySummary,
  discussion,
  voting,
  revote,
  eliminationResult,
  judgeHandoff,
  judgeTurn,
  judgeResult,
  victory,
}

class JudgeState {
  const JudgeState({
    this.pendingJudgeId,
    this.pendingTargetId,
    this.didAct = false,
    this.wasCorrect = false,
    this.eliminatedPlayerId,
    this.chosenTargetId,
  });

  final String? pendingJudgeId;
  final String? pendingTargetId;
  final bool didAct;
  final bool wasCorrect;
  final String? eliminatedPlayerId;
  final String? chosenTargetId;

  Map<String, dynamic> toJson() => {
        'pendingJudgeId': pendingJudgeId,
        'pendingTargetId': pendingTargetId,
        'didAct': didAct,
        'wasCorrect': wasCorrect,
        'eliminatedPlayerId': eliminatedPlayerId,
        'chosenTargetId': chosenTargetId,
      };

  factory JudgeState.fromJson(Map<String, dynamic> json) {
    return JudgeState(
      pendingJudgeId: json['pendingJudgeId'] as String?,
      pendingTargetId: json['pendingTargetId'] as String?,
      didAct: json['didAct'] as bool? ?? false,
      wasCorrect: json['wasCorrect'] as bool? ?? false,
      eliminatedPlayerId: json['eliminatedPlayerId'] as String?,
      chosenTargetId: json['chosenTargetId'] as String?,
    );
  }
}

enum WinningFaction { town, mafia, jester, draw }

class VotingState {
  const VotingState({
    this.tallies = const {},
    this.skipVotes = 0,
    this.secretBallots = const {},
    this.secretVoterIndex = 0,
    this.runoffCandidateIds = const [],
    this.isRunoff = false,
    this.lastEliminatedPlayerId,
    this.lastOutcomeWasSkip = false,
    this.lastOutcomeWasTie = false,
  });

  final Map<String, int> tallies;
  final int skipVotes;
  final Map<String, String?> secretBallots;
  final int secretVoterIndex;
  final List<String> runoffCandidateIds;
  final bool isRunoff;
  final String? lastEliminatedPlayerId;
  final bool lastOutcomeWasSkip;
  final bool lastOutcomeWasTie;

  VotingState copyWith({
    Map<String, int>? tallies,
    int? skipVotes,
    Map<String, String?>? secretBallots,
    int? secretVoterIndex,
    List<String>? runoffCandidateIds,
    bool? isRunoff,
    String? lastEliminatedPlayerId,
    bool clearLastEliminated = false,
    bool? lastOutcomeWasSkip,
    bool? lastOutcomeWasTie,
  }) {
    return VotingState(
      tallies: tallies ?? this.tallies,
      skipVotes: skipVotes ?? this.skipVotes,
      secretBallots: secretBallots ?? this.secretBallots,
      secretVoterIndex: secretVoterIndex ?? this.secretVoterIndex,
      runoffCandidateIds: runoffCandidateIds ?? this.runoffCandidateIds,
      isRunoff: isRunoff ?? this.isRunoff,
      lastEliminatedPlayerId: clearLastEliminated
          ? null
          : (lastEliminatedPlayerId ?? this.lastEliminatedPlayerId),
      lastOutcomeWasSkip: lastOutcomeWasSkip ?? this.lastOutcomeWasSkip,
      lastOutcomeWasTie: lastOutcomeWasTie ?? this.lastOutcomeWasTie,
    );
  }

  Map<String, dynamic> toJson() => {
        'tallies': tallies,
        'skipVotes': skipVotes,
        'secretBallots': secretBallots,
        'secretVoterIndex': secretVoterIndex,
        'runoffCandidateIds': runoffCandidateIds,
        'isRunoff': isRunoff,
        'lastEliminatedPlayerId': lastEliminatedPlayerId,
        'lastOutcomeWasSkip': lastOutcomeWasSkip,
        'lastOutcomeWasTie': lastOutcomeWasTie,
      };

  factory VotingState.fromJson(Map<String, dynamic> json) {
    final rawTallies = json['tallies'] as Map<String, dynamic>? ?? const {};
    final rawBallots =
        json['secretBallots'] as Map<String, dynamic>? ?? const {};
    return VotingState(
      tallies: rawTallies.map((k, v) => MapEntry(k, v as int)),
      skipVotes: json['skipVotes'] as int? ?? 0,
      secretBallots: rawBallots.map((k, v) => MapEntry(k, v as String?)),
      secretVoterIndex: json['secretVoterIndex'] as int? ?? 0,
      runoffCandidateIds:
          (json['runoffCandidateIds'] as List<dynamic>? ?? const [])
              .cast<String>(),
      isRunoff: json['isRunoff'] as bool? ?? false,
      lastEliminatedPlayerId: json['lastEliminatedPlayerId'] as String?,
      lastOutcomeWasSkip: json['lastOutcomeWasSkip'] as bool? ?? false,
      lastOutcomeWasTie: json['lastOutcomeWasTie'] as bool? ?? false,
    );
  }
}

class TimerState {
  const TimerState({
    this.phaseEndsAtMs,
    this.remainingWhenPausedMs,
    this.totalDurationMs = 0,
    this.isRunning = false,
  });

  final int? phaseEndsAtMs;
  final int? remainingWhenPausedMs;
  final int totalDurationMs;
  final bool isRunning;

  int remainingMsNow(int nowMs) {
    if (!isRunning) {
      return (remainingWhenPausedMs ?? totalDurationMs).clamp(0, totalDurationMs);
    }
    if (phaseEndsAtMs == null) return 0;
    return (phaseEndsAtMs! - nowMs).clamp(0, totalDurationMs);
  }

  TimerState copyWith({
    int? phaseEndsAtMs,
    bool clearPhaseEndsAt = false,
    int? remainingWhenPausedMs,
    bool clearRemaining = false,
    int? totalDurationMs,
    bool? isRunning,
  }) {
    return TimerState(
      phaseEndsAtMs:
          clearPhaseEndsAt ? null : (phaseEndsAtMs ?? this.phaseEndsAtMs),
      remainingWhenPausedMs: clearRemaining
          ? null
          : (remainingWhenPausedMs ?? this.remainingWhenPausedMs),
      totalDurationMs: totalDurationMs ?? this.totalDurationMs,
      isRunning: isRunning ?? this.isRunning,
    );
  }

  Map<String, dynamic> toJson() => {
        'phaseEndsAtMs': phaseEndsAtMs,
        'remainingWhenPausedMs': remainingWhenPausedMs,
        'totalDurationMs': totalDurationMs,
        'isRunning': isRunning,
      };

  factory TimerState.fromJson(Map<String, dynamic> json) {
    return TimerState(
      phaseEndsAtMs: json['phaseEndsAtMs'] as int?,
      remainingWhenPausedMs: json['remainingWhenPausedMs'] as int?,
      totalDurationMs: json['totalDurationMs'] as int? ?? 0,
      isRunning: json['isRunning'] as bool? ?? false,
    );
  }
}

class GameState {
  const GameState({
    this.schemaVersion = kGameStateSchemaVersion,
    required this.matchId,
    required this.phase,
    required this.roundNumber,
    required this.config,
    required this.players,
    this.activeTurnIndex = 0,
    this.pendingNightActions = const [],
    this.lastNightResult,
    this.voting = const VotingState(),
    this.judge = const JudgeState(),
    this.events = const [],
    this.timer = const TimerState(),
    this.winningFactions = const [],
    this.jesterHasWon = false,
    this.updatedAtMs = 0,
    this.randomSeed = 0,
  });

  final int schemaVersion;
  final String matchId;
  final GamePhase phase;
  final int roundNumber;
  final GameConfig config;
  final List<Player> players;
  final int activeTurnIndex;
  final List<NightAction> pendingNightActions;
  final NightResult? lastNightResult;
  final VotingState voting;
  final JudgeState judge;
  final List<GameEvent> events;
  final TimerState timer;
  final List<WinningFaction> winningFactions;
  final bool jesterHasWon;
  final int updatedAtMs;
  final int randomSeed;

  List<Player> get livingPlayers =>
      players.where((p) => p.isAlive).toList(growable: false);

  Player? playerById(String id) {
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  Player? get activePlayer {
    if (phase == GamePhase.roleDealHandoff || phase == GamePhase.roleReveal) {
      if (activeTurnIndex >= 0 && activeTurnIndex < players.length) {
        return players[activeTurnIndex];
      }
      return null;
    }
    final living = livingPlayers;
    if (activeTurnIndex >= 0 && activeTurnIndex < living.length) {
      return living[activeTurnIndex];
    }
    return null;
  }

  bool get isResumable =>
      phase != GamePhase.setup && phase != GamePhase.victory;

  GameState copyWith({
    int? schemaVersion,
    String? matchId,
    GamePhase? phase,
    int? roundNumber,
    GameConfig? config,
    List<Player>? players,
    int? activeTurnIndex,
    List<NightAction>? pendingNightActions,
    NightResult? lastNightResult,
    bool clearLastNightResult = false,
    VotingState? voting,
    JudgeState? judge,
    List<GameEvent>? events,
    TimerState? timer,
    List<WinningFaction>? winningFactions,
    bool? jesterHasWon,
    int? updatedAtMs,
    int? randomSeed,
  }) {
    return GameState(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      matchId: matchId ?? this.matchId,
      phase: phase ?? this.phase,
      roundNumber: roundNumber ?? this.roundNumber,
      config: config ?? this.config,
      players: players ?? this.players,
      activeTurnIndex: activeTurnIndex ?? this.activeTurnIndex,
      pendingNightActions: pendingNightActions ?? this.pendingNightActions,
      lastNightResult: clearLastNightResult
          ? null
          : (lastNightResult ?? this.lastNightResult),
      voting: voting ?? this.voting,
      judge: judge ?? this.judge,
      events: events ?? this.events,
      timer: timer ?? this.timer,
      winningFactions: winningFactions ?? this.winningFactions,
      jesterHasWon: jesterHasWon ?? this.jesterHasWon,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      randomSeed: randomSeed ?? this.randomSeed,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'matchId': matchId,
        'phase': phase.name,
        'roundNumber': roundNumber,
        'config': config.toJson(),
        'players': players.map((p) => p.toJson()).toList(),
        'activeTurnIndex': activeTurnIndex,
        'pendingNightActions':
            pendingNightActions.map((a) => a.toJson()).toList(),
        'lastNightResult': lastNightResult?.toJson(),
        'voting': voting.toJson(),
        'judge': judge.toJson(),
        'events': events.map((e) => e.toJson()).toList(),
        'timer': timer.toJson(),
        'winningFactions': winningFactions.map((w) => w.name).toList(),
        'jesterHasWon': jesterHasWon,
        'updatedAtMs': updatedAtMs,
        'randomSeed': randomSeed,
      };

  factory GameState.fromJson(Map<String, dynamic> json) {
    final version = json['schemaVersion'] as int? ?? 0;
    if (version != kGameStateSchemaVersion) {
      throw FormatException(
        'Unsupported GameState schemaVersion: $version (expected $kGameStateSchemaVersion)',
      );
    }
    return GameState(
      schemaVersion: version,
      matchId: json['matchId'] as String,
      phase: GamePhase.values.byName(json['phase'] as String),
      roundNumber: json['roundNumber'] as int,
      config: GameConfig.fromJson(json['config'] as Map<String, dynamic>),
      players: (json['players'] as List<dynamic>)
          .map((e) => Player.fromJson(e as Map<String, dynamic>))
          .toList(),
      activeTurnIndex: json['activeTurnIndex'] as int? ?? 0,
      pendingNightActions:
          (json['pendingNightActions'] as List<dynamic>? ?? const [])
              .map((e) => NightAction.fromJson(e as Map<String, dynamic>))
              .toList(),
      lastNightResult: json['lastNightResult'] == null
          ? null
          : NightResult.fromJson(
              json['lastNightResult'] as Map<String, dynamic>,
            ),
      voting: json['voting'] == null
          ? const VotingState()
          : VotingState.fromJson(json['voting'] as Map<String, dynamic>),
      judge: json['judge'] == null
          ? const JudgeState()
          : JudgeState.fromJson(json['judge'] as Map<String, dynamic>),
      events: (json['events'] as List<dynamic>? ?? const [])
          .map((e) => GameEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
      timer: json['timer'] == null
          ? const TimerState()
          : TimerState.fromJson(json['timer'] as Map<String, dynamic>),
      winningFactions: (json['winningFactions'] as List<dynamic>? ?? const [])
          .map((e) => WinningFaction.values.byName(e as String))
          .toList(),
      jesterHasWon: json['jesterHasWon'] as bool? ?? false,
      updatedAtMs: json['updatedAtMs'] as int? ?? 0,
      randomSeed: json['randomSeed'] as int? ?? 0,
    );
  }
}
