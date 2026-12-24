import '../models/game_config.dart';
import '../models/role.dart';

enum BalanceTendency { favorsMafia, balanced, favorsTown }

class BalanceAssessment {
  const BalanceAssessment({
    required this.score,
    required this.tendency,
    required this.label,
    required this.villagerCount,
  });

  final double score;
  final BalanceTendency tendency;
  final String label;
  final int villagerCount;
}

class SetupValidationResult {
  const SetupValidationResult({required this.errors});

  final List<String> errors;

  bool get isValid => errors.isEmpty;
}

class BalanceCalculator {
  static const int minPlayers = 4;
  static const int maxPlayers = 20;
  static const int maxPlayerNameLength = 16;

  static GameConfig recommendedConfig(
    int playerCount, {
    GameMode mode = GameMode.passAndPlay,
  }) {
    final count = playerCount.clamp(minPlayers, maxPlayers);
    if (count == 4) {
      return GameConfig(
        mode: mode,
        mafiaCount: 1,
        doctorCount: 1,
        detectiveCount: 0,
      );
    }
    if (count <= 6) {
      return GameConfig(
        mode: mode,
        mafiaCount: 1,
        doctorCount: 1,
        detectiveCount: 1,
        jesterCount: count == 6 ? 1 : 0,
      );
    }
    if (count <= 8) {
      return GameConfig(
        mode: mode,
        mafiaCount: 2,
        doctorCount: 1,
        detectiveCount: 1,
        jesterCount: count == 8 ? 1 : 0,
      );
    }
    if (count <= 10) {
      return GameConfig(
        mode: mode,
        mafiaCount: 2,
        doctorCount: 1,
        detectiveCount: 1,
        bodyguardCount: 1,
        jesterCount: count == 10 ? 1 : 0,
      );
    }
    if (count <= 13) {
      return GameConfig(
        mode: mode,
        mafiaCount: 3,
        doctorCount: 1,
        detectiveCount: 1,
        bodyguardCount: 1,
        vigilanteCount: 1,
        jesterCount: count >= 12 ? 1 : 0,
      );
    }
    return GameConfig(
      mode: mode,
      mafiaCount: 4,
      doctorCount: 1,
      detectiveCount: 1,
      bodyguardCount: 1,
      vigilanteCount: 1,
      jesterCount: 1,
    );
  }

  static SetupValidationResult validateSetup(
    List<String> rawPlayerNames,
    GameConfig config,
  ) {
    final errors = <String>[];
    final seenLower = <String>{};

    if (rawPlayerNames.length < minPlayers) {
      errors.add('Add at least $minPlayers players to start.');
    }
    if (rawPlayerNames.length > maxPlayers) {
      errors.add('Maximum $maxPlayers players supported for Pass & Play.');
    }

    for (final raw in rawPlayerNames) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) {
        errors.add('Player names cannot be empty.');
        break;
      }
      if (trimmed.length > maxPlayerNameLength) {
        errors.add(
          '"$trimmed" exceeds $maxPlayerNameLength characters.',
        );
      }
      final key = trimmed.toLowerCase();
      if (!seenLower.add(key)) {
        errors.add('Duplicate player name: "$trimmed".');
      }
    }

    final count = rawPlayerNames.length;
    if (config.mafiaCount < 1) {
      errors.add('At least 1 Mafia member is required.');
    }
    if (config.totalAssignedSpecialRoles > count) {
      errors.add(
        'Selected roles (${config.totalAssignedSpecialRoles}) exceed player count ($count).',
      );
    }

    return SetupValidationResult(errors: errors);
  }

  static BalanceAssessment evaluate(int playerCount, GameConfig config) {
    final villagers =
        (playerCount - config.totalAssignedSpecialRoles).clamp(0, playerCount);
    final rawScore =
        config.mafiaCount * RoleId.mafia.info.balanceWeight +
        config.doctorCount * RoleId.doctor.info.balanceWeight +
        config.detectiveCount * RoleId.detective.info.balanceWeight +
        config.jesterCount * RoleId.jester.info.balanceWeight +
        config.vigilanteCount * RoleId.vigilante.info.balanceWeight +
        config.bodyguardCount * RoleId.bodyguard.info.balanceWeight +
        config.judgeCount * RoleId.judge.info.balanceWeight +
        villagers * RoleId.villager.info.balanceWeight;

    // Neutral target sits around +1.0 to +4.0 because Town starts without info.
    if (rawScore < 0.0) {
      return BalanceAssessment(
        score: rawScore,
        tendency: BalanceTendency.favorsMafia,
        label: 'Favors Mafia',
        villagerCount: villagers,
      );
    }
    if (rawScore > 5.0) {
      return BalanceAssessment(
        score: rawScore,
        tendency: BalanceTendency.favorsTown,
        label: 'Favors Town',
        villagerCount: villagers,
      );
    }
    return BalanceAssessment(
      score: rawScore,
      tendency: BalanceTendency.balanced,
      label: 'Balanced',
      villagerCount: villagers,
    );
  }
}
