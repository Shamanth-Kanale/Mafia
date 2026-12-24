enum GameEventType {
  gameStarted,
  nightPeaceful,
  nightKill,
  nightSaved,
  bodyguardSacrifice,
  vigilanteShot,
  vigilanteGuilt,
  investigation,
  dayElimination,
  daySkip,
  dayTieNoKill,
  judgeExecuted,
  judgeBackfired,
  playerRemoved,
  jesterWon,
  gameEnded,
}

class GameEvent {
  const GameEvent({
    required this.id,
    required this.roundNumber,
    required this.isNight,
    required this.type,
    required this.description,
    this.actorId,
    this.targetId,
    this.isPublic = true,
  });

  final String id;
  final int roundNumber;
  final bool isNight;
  final GameEventType type;
  final String description;
  final String? actorId;
  final String? targetId;
  final bool isPublic;

  Map<String, dynamic> toJson() => {
        'id': id,
        'roundNumber': roundNumber,
        'isNight': isNight,
        'type': type.name,
        'description': description,
        'actorId': actorId,
        'targetId': targetId,
        'isPublic': isPublic,
      };

  factory GameEvent.fromJson(Map<String, dynamic> json) {
    return GameEvent(
      id: json['id'] as String,
      roundNumber: json['roundNumber'] as int,
      isNight: json['isNight'] as bool,
      type: GameEventType.values.byName(json['type'] as String),
      description: json['description'] as String,
      actorId: json['actorId'] as String?,
      targetId: json['targetId'] as String?,
      isPublic: json['isPublic'] as bool? ?? true,
    );
  }
}
