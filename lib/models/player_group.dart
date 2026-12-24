class PlayerGroup {
  const PlayerGroup({
    required this.id,
    required this.name,
    required this.playerNames,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final List<String> playerNames;
  final int updatedAtMs;

  PlayerGroup copyWith({
    String? id,
    String? name,
    List<String>? playerNames,
    int? updatedAtMs,
  }) {
    return PlayerGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      playerNames: playerNames ?? this.playerNames,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'playerNames': playerNames,
        'updatedAtMs': updatedAtMs,
      };

  factory PlayerGroup.fromJson(Map<String, dynamic> json) {
    return PlayerGroup(
      id: json['id'] as String,
      name: json['name'] as String,
      playerNames: (json['playerNames'] as List<dynamic>).cast<String>(),
      updatedAtMs: json['updatedAtMs'] as int? ?? 0,
    );
  }
}
