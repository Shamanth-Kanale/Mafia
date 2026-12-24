import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_pass_and_play/engine/win_checker.dart';
import 'package:mafia_pass_and_play/models/game_config.dart';
import 'package:mafia_pass_and_play/models/game_state.dart';
import 'package:mafia_pass_and_play/models/player.dart';
import 'package:mafia_pass_and_play/models/role.dart';

void main() {
  group('WinChecker', () {
    test('Town wins when all Mafia are eliminated', () {
      final res = WinChecker.evaluate(
        players: const [
          Player(id: 'm1', name: 'M', seatIndex: 0, role: RoleId.mafia, isAlive: false),
          Player(id: 'v1', name: 'V', seatIndex: 1, role: RoleId.villager),
        ],
        config: const GameConfig(),
        jesterAlreadyWon: false,
      );
      expect(res.hasEnded, isTrue);
      expect(res.winningFactions, [WinningFaction.town]);
    });

    test('Jester counts as non-Mafia for parity (1M + 1V + 1J stays ongoing)', () {
      final res = WinChecker.evaluate(
        players: const [
          Player(id: 'm1', name: 'M', seatIndex: 0, role: RoleId.mafia),
          Player(id: 'v1', name: 'V', seatIndex: 1, role: RoleId.villager),
          Player(id: 'j1', name: 'J', seatIndex: 2, role: RoleId.jester),
        ],
        config: const GameConfig(),
        jesterAlreadyWon: false,
      );
      expect(res.hasEnded, isFalse);
    });

    test('Mafia wins when living Mafia >= living non-Mafia', () {
      final res = WinChecker.evaluate(
        players: const [
          Player(id: 'm1', name: 'M', seatIndex: 0, role: RoleId.mafia),
          Player(id: 'v1', name: 'V', seatIndex: 1, role: RoleId.villager),
        ],
        config: const GameConfig(),
        jesterAlreadyWon: false,
      );
      expect(res.hasEnded, isTrue);
      expect(res.winningFactions, [WinningFaction.mafia]);
    });

    test('Jester voted out ends match immediately by default', () {
      final res = WinChecker.evaluate(
        players: const [
          Player(id: 'm1', name: 'M', seatIndex: 0, role: RoleId.mafia),
          Player(id: 'v1', name: 'V', seatIndex: 1, role: RoleId.villager),
          Player(id: 'v2', name: 'V2', seatIndex: 2, role: RoleId.villager),
          Player(id: 'j1', name: 'J', seatIndex: 3, role: RoleId.jester, isAlive: false, isEliminatedByVote: true),
        ],
        config: const GameConfig(continueAfterJesterWin: false),
        jesterAlreadyWon: false,
        dayEliminatedPlayerId: 'j1',
      );
      expect(res.hasEnded, isTrue);
      expect(res.winningFactions, [WinningFaction.jester]);
      expect(res.jesterJustWon, isTrue);
    });

    test('Simultaneous mutual destruction respects draw setting', () {
      final res = WinChecker.evaluate(
        players: const [
          Player(id: 'm1', name: 'M', seatIndex: 0, role: RoleId.mafia, isAlive: false),
          Player(id: 'v1', name: 'V', seatIndex: 1, role: RoleId.villager, isAlive: false),
        ],
        config: const GameConfig(simultaneousWinRule: SimultaneousWinRule.draw),
        jesterAlreadyWon: false,
      );
      expect(res.hasEnded, isTrue);
      expect(res.winningFactions, [WinningFaction.draw]);
    });
  });
}
