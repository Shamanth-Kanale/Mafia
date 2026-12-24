import 'role.dart';

class Player {
  const Player({
    required this.id,
    required this.name,
    required this.seatIndex,
    required this.role,
    this.isAlive = true,
    this.isEliminatedByVote = false,
    this.eliminatedOnRound,
    this.eliminatedAtNight = false,
    this.lastProtectedTargetId,
    this.vigilanteAmmo = 0,
    this.vigilantePendingSuicide = false,
    this.investigationResults = const {},
    this.hasViewedRole = false,
    this.isRemovedMidGame = false,
    this.isGodfather = false,
    this.judgeAbilityUsed = false,
  });

  final String id;
  final String name;
  final int seatIndex;
  final RoleId role;
  final bool isAlive;
  final bool isEliminatedByVote;
  final int? eliminatedOnRound;
  final bool eliminatedAtNight;
  final String? lastProtectedTargetId;
  final int vigilanteAmmo;
  final bool vigilantePendingSuicide;
  final Map<String, bool> investigationResults;
  final bool hasViewedRole;
  final bool isRemovedMidGame;
  final bool isGodfather;
  final bool judgeAbilityUsed;

  RoleInfo get roleInfo => role.info;
  Team get team => roleInfo.team;

  Player copyWith({
    String? id,
    String? name,
    int? seatIndex,
    RoleId? role,
    bool? isAlive,
    bool? isEliminatedByVote,
    int? eliminatedOnRound,
    bool clearEliminatedOnRound = false,
    bool? eliminatedAtNight,
    String? lastProtectedTargetId,
    bool clearLastProtectedTargetId = false,
    int? vigilanteAmmo,
    bool? vigilantePendingSuicide,
    Map<String, bool>? investigationResults,
    bool? hasViewedRole,
    bool? isRemovedMidGame,
    bool? isGodfather,
    bool? judgeAbilityUsed,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      seatIndex: seatIndex ?? this.seatIndex,
      role: role ?? this.role,
      isAlive: isAlive ?? this.isAlive,
      isEliminatedByVote: isEliminatedByVote ?? this.isEliminatedByVote,
      eliminatedOnRound: clearEliminatedOnRound
          ? null
          : (eliminatedOnRound ?? this.eliminatedOnRound),
      eliminatedAtNight: eliminatedAtNight ?? this.eliminatedAtNight,
      lastProtectedTargetId: clearLastProtectedTargetId
          ? null
          : (lastProtectedTargetId ?? this.lastProtectedTargetId),
      vigilanteAmmo: vigilanteAmmo ?? this.vigilanteAmmo,
      vigilantePendingSuicide:
          vigilantePendingSuicide ?? this.vigilantePendingSuicide,
      investigationResults: investigationResults ?? this.investigationResults,
      hasViewedRole: hasViewedRole ?? this.hasViewedRole,
      isRemovedMidGame: isRemovedMidGame ?? this.isRemovedMidGame,
      isGodfather: isGodfather ?? this.isGodfather,
      judgeAbilityUsed: judgeAbilityUsed ?? this.judgeAbilityUsed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'seatIndex': seatIndex,
        'role': role.name,
        'isAlive': isAlive,
        'isEliminatedByVote': isEliminatedByVote,
        'eliminatedOnRound': eliminatedOnRound,
        'eliminatedAtNight': eliminatedAtNight,
        'lastProtectedTargetId': lastProtectedTargetId,
        'vigilanteAmmo': vigilanteAmmo,
        'vigilantePendingSuicide': vigilantePendingSuicide,
        'investigationResults': investigationResults,
        'hasViewedRole': hasViewedRole,
        'isRemovedMidGame': isRemovedMidGame,
        'isGodfather': isGodfather,
        'judgeAbilityUsed': judgeAbilityUsed,
      };

  factory Player.fromJson(Map<String, dynamic> json) {
    final rawResults = json['investigationResults'] as Map<String, dynamic>?;
    return Player(
      id: json['id'] as String,
      name: json['name'] as String,
      seatIndex: json['seatIndex'] as int,
      role: RoleId.values.byName(json['role'] as String),
      isAlive: json['isAlive'] as bool? ?? true,
      isEliminatedByVote: json['isEliminatedByVote'] as bool? ?? false,
      eliminatedOnRound: json['eliminatedOnRound'] as int?,
      eliminatedAtNight: json['eliminatedAtNight'] as bool? ?? false,
      lastProtectedTargetId: json['lastProtectedTargetId'] as String?,
      vigilanteAmmo: json['vigilanteAmmo'] as int? ?? 0,
      vigilantePendingSuicide:
          json['vigilantePendingSuicide'] as bool? ?? false,
      investigationResults: rawResults == null
          ? const {}
          : rawResults.map((k, v) => MapEntry(k, v as bool)),
      hasViewedRole: json['hasViewedRole'] as bool? ?? false,
      isRemovedMidGame: json['isRemovedMidGame'] as bool? ?? false,
      isGodfather: json['isGodfather'] as bool? ?? false,
      judgeAbilityUsed: json['judgeAbilityUsed'] as bool? ?? false,
    );
  }
}
