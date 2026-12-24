enum NightActionType {
  none,
  mafiaKill,
  doctorSave,
  detectiveInvestigate,
  vigilanteShoot,
  bodyguardGuard,
  dummyWatch,
}

class NightAction {
  const NightAction({
    required this.actorId,
    required this.type,
    required this.nightNumber,
    this.targetId,
  });

  final String actorId;
  final NightActionType type;
  final int nightNumber;
  final String? targetId;

  Map<String, dynamic> toJson() => {
        'actorId': actorId,
        'type': type.name,
        'nightNumber': nightNumber,
        'targetId': targetId,
      };

  factory NightAction.fromJson(Map<String, dynamic> json) {
    return NightAction(
      actorId: json['actorId'] as String,
      type: NightActionType.values.byName(json['type'] as String),
      nightNumber: json['nightNumber'] as int,
      targetId: json['targetId'] as String?,
    );
  }
}
