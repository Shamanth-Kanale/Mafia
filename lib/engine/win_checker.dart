import '../models/game_config.dart';
import '../models/game_state.dart';
import '../models/player.dart';
import '../models/role.dart';

class WinCheckResult {
  const WinCheckResult({
    required this.hasEnded,
    required this.winningFactions,
    this.jesterJustWon = false,
  });

  const WinCheckResult.ongoing({this.jesterJustWon = false})
      : hasEnded = false,
        winningFactions = const [];

  final bool hasEnded;
  final List<WinningFaction> winningFactions;
  final bool jesterJustWon;
}

class WinChecker {
  static WinCheckResult evaluate({
    required List<Player> players,
    required GameConfig config,
    required bool jesterAlreadyWon,
    String? dayEliminatedPlayerId,
  }) {
    var jesterWonNow = false;
    if (dayEliminatedPlayerId != null) {
      final eliminated = players.where((p) => p.id == dayEliminatedPlayerId);
      if (eliminated.isNotEmpty && eliminated.first.role == RoleId.jester) {
        jesterWonNow = true;
        if (!config.continueAfterJesterWin) {
          return const WinCheckResult(
            hasEnded: true,
            winningFactions: [WinningFaction.jester],
            jesterJustWon: true,
          );
        }
      }
    }

    final living = players.where((p) => p.isAlive).toList(growable: false);
    final livingMafia = living.where((p) => p.team == Team.mafia).length;
    final livingTown = living.where((p) => p.team == Team.town).length;
    // Jester-safe parity: Solo roles count toward non-Mafia so Mafia doesn't
    // steal an instant win when non-Mafia players still hold a voting majority.
    final livingNonMafia = living.where((p) => p.team != Team.mafia).length;

    final jesterInWinners = jesterAlreadyWon || jesterWonNow;

    // Simultaneous mutual destruction (e.g. last Mafia and last Town die at night).
    if (livingMafia == 0 && livingTown == 0) {
      final winners = <WinningFaction>[
        config.simultaneousWinRule == SimultaneousWinRule.townWins
            ? WinningFaction.town
            : WinningFaction.draw,
        if (jesterInWinners) WinningFaction.jester,
      ];
      return WinCheckResult(
        hasEnded: true,
        winningFactions: winners,
        jesterJustWon: jesterWonNow,
      );
    }

    if (livingMafia == 0) {
      return WinCheckResult(
        hasEnded: true,
        winningFactions: [
          WinningFaction.town,
          if (jesterInWinners) WinningFaction.jester,
        ],
        jesterJustWon: jesterWonNow,
      );
    }

    if (livingMafia >= livingNonMafia) {
      return WinCheckResult(
        hasEnded: true,
        winningFactions: [
          WinningFaction.mafia,
          if (jesterInWinners) WinningFaction.jester,
        ],
        jesterJustWon: jesterWonNow,
      );
    }

    return WinCheckResult.ongoing(jesterJustWon: jesterWonNow);
  }
}
