import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_pass_and_play/engine/balance_calculator.dart';
import 'package:mafia_pass_and_play/models/game_config.dart';

void main() {
  group('BalanceCalculator', () {
    test('Rejects duplicate player names case-insensitively', () {
      final res = BalanceCalculator.validateSetup(
        ['Alice', 'alice', 'Bob', 'Charlie'],
        const GameConfig(mafiaCount: 1, doctorCount: 1, detectiveCount: 0),
      );
      expect(res.isValid, isFalse);
      expect(res.errors.join(' '), contains('Duplicate'));
    });

    test('Rejects fewer than 4 players', () {
      final res = BalanceCalculator.validateSetup(
        ['Alice', 'Bob', 'Charlie'],
        const GameConfig(mafiaCount: 1, doctorCount: 0, detectiveCount: 0),
      );
      expect(res.isValid, isFalse);
    });

    test('Allows Mafia >= non-Mafia so players decide role balance', () {
      final res = BalanceCalculator.validateSetup(
        ['A', 'B', 'C', 'D'],
        const GameConfig(mafiaCount: 2, doctorCount: 0, detectiveCount: 0),
      );
      expect(res.isValid, isTrue);
    });

    test('Recommended config is valid for every size 4..16', () {
      for (var n = 4; n <= 16; n++) {
        final names = List.generate(n, (i) => 'P$i');
        final cfg = BalanceCalculator.recommendedConfig(n);
        expect(BalanceCalculator.validateSetup(names, cfg).isValid, isTrue);
      }
    });
  });
}
