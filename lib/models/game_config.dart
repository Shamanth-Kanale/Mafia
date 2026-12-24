enum GameMode { passAndPlay, moderator }

enum MafiaTieBreaker { random, godfather, noKill }

enum SimultaneousWinRule { townWins, draw }

enum NightProtectionOrder { bodyguardFirst, doctorFirst }

enum VotingStyle { openTally, secretBallot }

enum DayTieRule { runoffRevote, noElimination }

class GameConfig {
  const GameConfig({
    this.mode = GameMode.passAndPlay,
    this.mafiaCount = 1,
    this.doctorCount = 1,
    this.detectiveCount = 1,
    this.jesterCount = 0,
    this.vigilanteCount = 0,
    this.bodyguardCount = 0,
    this.judgeCount = 0,
    this.discussionSeconds = 180,
    this.votingSeconds = 60,
    this.lastWordsSeconds = 30,
    this.noKillNightOne = false,
    this.dayOneNoLynch = false,
    this.allowDoctorConsecutiveSelfSave = false,
    this.allowBodyguardConsecutiveSameTarget = false,
    this.bodyguardInterceptsAllKills = true,
    this.nightProtectionOrder = NightProtectionOrder.bodyguardFirst,
    this.vigilanteGuiltEnabled = false,
    this.jesterReadsAsMafia = false,
    this.continueAfterJesterWin = false,
    this.revealRoleOnDeath = true,
    this.skipVoteEnabled = true,
    this.votingStyle = VotingStyle.openTally,
    this.dayTieRule = DayTieRule.runoffRevote,
    this.mafiaTieBreaker = MafiaTieBreaker.random,
    this.simultaneousWinRule = SimultaneousWinRule.townWins,
    this.lastWordsEnabled = true,
  });

  final GameMode mode;
  final int mafiaCount;
  final int doctorCount;
  final int detectiveCount;
  final int jesterCount;
  final int vigilanteCount;
  final int bodyguardCount;
  final int judgeCount;
  final int discussionSeconds;
  final int votingSeconds;
  final int lastWordsSeconds;
  final bool noKillNightOne;
  final bool dayOneNoLynch;
  final bool allowDoctorConsecutiveSelfSave;
  final bool allowBodyguardConsecutiveSameTarget;
  final bool bodyguardInterceptsAllKills;
  final NightProtectionOrder nightProtectionOrder;
  final bool vigilanteGuiltEnabled;
  final bool jesterReadsAsMafia;
  final bool continueAfterJesterWin;
  final bool revealRoleOnDeath;
  final bool skipVoteEnabled;
  final VotingStyle votingStyle;
  final DayTieRule dayTieRule;
  final MafiaTieBreaker mafiaTieBreaker;
  final SimultaneousWinRule simultaneousWinRule;
  final bool lastWordsEnabled;

  int get totalAssignedSpecialRoles =>
      mafiaCount +
      doctorCount +
      detectiveCount +
      jesterCount +
      vigilanteCount +
      bodyguardCount +
      judgeCount;

  GameConfig copyWith({
    GameMode? mode,
    int? mafiaCount,
    int? doctorCount,
    int? detectiveCount,
    int? jesterCount,
    int? vigilanteCount,
    int? bodyguardCount,
    int? judgeCount,
    int? discussionSeconds,
    int? votingSeconds,
    int? lastWordsSeconds,
    bool? noKillNightOne,
    bool? dayOneNoLynch,
    bool? allowDoctorConsecutiveSelfSave,
    bool? allowBodyguardConsecutiveSameTarget,
    bool? bodyguardInterceptsAllKills,
    NightProtectionOrder? nightProtectionOrder,
    bool? vigilanteGuiltEnabled,
    bool? jesterReadsAsMafia,
    bool? continueAfterJesterWin,
    bool? revealRoleOnDeath,
    bool? skipVoteEnabled,
    VotingStyle? votingStyle,
    DayTieRule? dayTieRule,
    MafiaTieBreaker? mafiaTieBreaker,
    SimultaneousWinRule? simultaneousWinRule,
    bool? lastWordsEnabled,
  }) {
    return GameConfig(
      mode: mode ?? this.mode,
      mafiaCount: mafiaCount ?? this.mafiaCount,
      doctorCount: doctorCount ?? this.doctorCount,
      detectiveCount: detectiveCount ?? this.detectiveCount,
      jesterCount: jesterCount ?? this.jesterCount,
      vigilanteCount: vigilanteCount ?? this.vigilanteCount,
      bodyguardCount: bodyguardCount ?? this.bodyguardCount,
      judgeCount: judgeCount ?? this.judgeCount,
      discussionSeconds: discussionSeconds ?? this.discussionSeconds,
      votingSeconds: votingSeconds ?? this.votingSeconds,
      lastWordsSeconds: lastWordsSeconds ?? this.lastWordsSeconds,
      noKillNightOne: noKillNightOne ?? this.noKillNightOne,
      dayOneNoLynch: dayOneNoLynch ?? this.dayOneNoLynch,
      allowDoctorConsecutiveSelfSave:
          allowDoctorConsecutiveSelfSave ?? this.allowDoctorConsecutiveSelfSave,
      allowBodyguardConsecutiveSameTarget:
          allowBodyguardConsecutiveSameTarget ??
              this.allowBodyguardConsecutiveSameTarget,
      bodyguardInterceptsAllKills:
          bodyguardInterceptsAllKills ?? this.bodyguardInterceptsAllKills,
      nightProtectionOrder: nightProtectionOrder ?? this.nightProtectionOrder,
      vigilanteGuiltEnabled:
          vigilanteGuiltEnabled ?? this.vigilanteGuiltEnabled,
      jesterReadsAsMafia: jesterReadsAsMafia ?? this.jesterReadsAsMafia,
      continueAfterJesterWin:
          continueAfterJesterWin ?? this.continueAfterJesterWin,
      revealRoleOnDeath: revealRoleOnDeath ?? this.revealRoleOnDeath,
      skipVoteEnabled: skipVoteEnabled ?? this.skipVoteEnabled,
      votingStyle: votingStyle ?? this.votingStyle,
      dayTieRule: dayTieRule ?? this.dayTieRule,
      mafiaTieBreaker: mafiaTieBreaker ?? this.mafiaTieBreaker,
      simultaneousWinRule: simultaneousWinRule ?? this.simultaneousWinRule,
      lastWordsEnabled: lastWordsEnabled ?? this.lastWordsEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'mafiaCount': mafiaCount,
        'doctorCount': doctorCount,
        'detectiveCount': detectiveCount,
        'jesterCount': jesterCount,
        'vigilanteCount': vigilanteCount,
        'bodyguardCount': bodyguardCount,
        'judgeCount': judgeCount,
        'discussionSeconds': discussionSeconds,
        'votingSeconds': votingSeconds,
        'lastWordsSeconds': lastWordsSeconds,
        'noKillNightOne': noKillNightOne,
        'dayOneNoLynch': dayOneNoLynch,
        'allowDoctorConsecutiveSelfSave': allowDoctorConsecutiveSelfSave,
        'allowBodyguardConsecutiveSameTarget':
            allowBodyguardConsecutiveSameTarget,
        'bodyguardInterceptsAllKills': bodyguardInterceptsAllKills,
        'nightProtectionOrder': nightProtectionOrder.name,
        'vigilanteGuiltEnabled': vigilanteGuiltEnabled,
        'jesterReadsAsMafia': jesterReadsAsMafia,
        'continueAfterJesterWin': continueAfterJesterWin,
        'revealRoleOnDeath': revealRoleOnDeath,
        'skipVoteEnabled': skipVoteEnabled,
        'votingStyle': votingStyle.name,
        'dayTieRule': dayTieRule.name,
        'mafiaTieBreaker': mafiaTieBreaker.name,
        'simultaneousWinRule': simultaneousWinRule.name,
        'lastWordsEnabled': lastWordsEnabled,
      };

  factory GameConfig.fromJson(Map<String, dynamic> json) {
    return GameConfig(
      mode: GameMode.values.byName(json['mode'] as String? ?? 'passAndPlay'),
      mafiaCount: json['mafiaCount'] as int? ?? 1,
      doctorCount: json['doctorCount'] as int? ?? 1,
      detectiveCount: json['detectiveCount'] as int? ?? 1,
      jesterCount: json['jesterCount'] as int? ?? 0,
      vigilanteCount: json['vigilanteCount'] as int? ?? 0,
      bodyguardCount: json['bodyguardCount'] as int? ?? 0,
      judgeCount: json['judgeCount'] as int? ?? 0,
      discussionSeconds: json['discussionSeconds'] as int? ?? 180,
      votingSeconds: json['votingSeconds'] as int? ?? 60,
      lastWordsSeconds: json['lastWordsSeconds'] as int? ?? 30,
      noKillNightOne: json['noKillNightOne'] as bool? ?? false,
      dayOneNoLynch: json['dayOneNoLynch'] as bool? ?? false,
      allowDoctorConsecutiveSelfSave:
          json['allowDoctorConsecutiveSelfSave'] as bool? ?? false,
      allowBodyguardConsecutiveSameTarget:
          json['allowBodyguardConsecutiveSameTarget'] as bool? ?? false,
      bodyguardInterceptsAllKills:
          json['bodyguardInterceptsAllKills'] as bool? ?? true,
      nightProtectionOrder: NightProtectionOrder.values.byName(
        json['nightProtectionOrder'] as String? ?? 'bodyguardFirst',
      ),
      vigilanteGuiltEnabled: json['vigilanteGuiltEnabled'] as bool? ?? false,
      jesterReadsAsMafia: json['jesterReadsAsMafia'] as bool? ?? false,
      continueAfterJesterWin: json['continueAfterJesterWin'] as bool? ?? false,
      revealRoleOnDeath: json['revealRoleOnDeath'] as bool? ?? true,
      skipVoteEnabled: json['skipVoteEnabled'] as bool? ?? true,
      votingStyle:
          VotingStyle.values.byName(json['votingStyle'] as String? ?? 'openTally'),
      dayTieRule:
          DayTieRule.values.byName(json['dayTieRule'] as String? ?? 'runoffRevote'),
      mafiaTieBreaker: MafiaTieBreaker.values
          .byName(json['mafiaTieBreaker'] as String? ?? 'random'),
      simultaneousWinRule: SimultaneousWinRule.values
          .byName(json['simultaneousWinRule'] as String? ?? 'townWins'),
      lastWordsEnabled: json['lastWordsEnabled'] as bool? ?? true,
    );
  }
}
