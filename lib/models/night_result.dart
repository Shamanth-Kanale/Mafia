class DetectiveReport {
  const DetectiveReport({
    required this.detectiveId,
    required this.targetId,
    required this.isMafia,
    required this.nightNumber,
  });

  final String detectiveId;
  final String targetId;
  final bool isMafia;
  final int nightNumber;

  Map<String, dynamic> toJson() => {
        'detectiveId': detectiveId,
        'targetId': targetId,
        'isMafia': isMafia,
        'nightNumber': nightNumber,
      };

  factory DetectiveReport.fromJson(Map<String, dynamic> json) {
    return DetectiveReport(
      detectiveId: json['detectiveId'] as String,
      targetId: json['targetId'] as String,
      isMafia: json['isMafia'] as bool,
      nightNumber: json['nightNumber'] as int,
    );
  }
}

class NightResult {
  const NightResult({
    required this.nightNumber,
    this.killedPlayerIds = const [],
    this.savedPlayerIds = const [],
    this.bodyguardSacrifices = const {},
    this.mafiaResolvedTargetId,
    this.vigilanteTargetId,
    this.detectiveReports = const [],
    this.vigilanteSuicideIds = const [],
    this.flavorLine = '',
  });

  final int nightNumber;
  final List<String> killedPlayerIds;
  final List<String> savedPlayerIds;
  final Map<String, String> bodyguardSacrifices;
  final String? mafiaResolvedTargetId;
  final String? vigilanteTargetId;
  final List<DetectiveReport> detectiveReports;
  final List<String> vigilanteSuicideIds;
  final String flavorLine;

  bool get isPeaceful => killedPlayerIds.isEmpty;

  Map<String, dynamic> toJson() => {
        'nightNumber': nightNumber,
        'killedPlayerIds': killedPlayerIds,
        'savedPlayerIds': savedPlayerIds,
        'bodyguardSacrifices': bodyguardSacrifices,
        'mafiaResolvedTargetId': mafiaResolvedTargetId,
        'vigilanteTargetId': vigilanteTargetId,
        'detectiveReports': detectiveReports.map((r) => r.toJson()).toList(),
        'vigilanteSuicideIds': vigilanteSuicideIds,
        'flavorLine': flavorLine,
      };

  factory NightResult.fromJson(Map<String, dynamic> json) {
    final rawSacrifices =
        json['bodyguardSacrifices'] as Map<String, dynamic>? ?? const {};
    final rawReports = json['detectiveReports'] as List<dynamic>? ?? const [];
    return NightResult(
      nightNumber: json['nightNumber'] as int,
      killedPlayerIds:
          (json['killedPlayerIds'] as List<dynamic>? ?? const [])
              .cast<String>(),
      savedPlayerIds:
          (json['savedPlayerIds'] as List<dynamic>? ?? const [])
              .cast<String>(),
      bodyguardSacrifices:
          rawSacrifices.map((k, v) => MapEntry(k, v as String)),
      mafiaResolvedTargetId: json['mafiaResolvedTargetId'] as String?,
      vigilanteTargetId: json['vigilanteTargetId'] as String?,
      detectiveReports: rawReports
          .map((e) => DetectiveReport.fromJson(e as Map<String, dynamic>))
          .toList(),
      vigilanteSuicideIds:
          (json['vigilanteSuicideIds'] as List<dynamic>? ?? const [])
              .cast<String>(),
      flavorLine: json['flavorLine'] as String? ?? '',
    );
  }
}
