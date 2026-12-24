import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafia_pass_and_play/models/game_config.dart';
import 'package:mafia_pass_and_play/models/game_state.dart';
import 'package:mafia_pass_and_play/models/player.dart';
import 'package:mafia_pass_and_play/models/role.dart';
import 'package:mafia_pass_and_play/providers/settings_provider.dart';
import 'package:mafia_pass_and_play/screens/judge_screen.dart';
import 'package:mafia_pass_and_play/screens/night_pass_screen.dart';
import 'package:mafia_pass_and_play/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

GameState _buildNightState({required int activeTurnIndex}) {
  return GameState(
    matchId: 'm_leak',
    phase: GamePhase.nightPassTurn,
    roundNumber: 1,
    config: const GameConfig(mafiaCount: 2, detectiveCount: 1, judgeCount: 1),
    players: const [
      Player(id: 'm1', name: 'Maf1', seatIndex: 0, role: RoleId.mafia),
      Player(id: 'm2', name: 'Maf2', seatIndex: 1, role: RoleId.mafia),
      Player(id: 'c1', name: 'Civ1', seatIndex: 2, role: RoleId.villager),
      Player(id: 'd1', name: 'Det1', seatIndex: 3, role: RoleId.detective),
      Player(id: 'j1', name: 'Judge1', seatIndex: 4, role: RoleId.judge),
    ],
    activeTurnIndex: activeTurnIndex,
  );
}

void main() {
  testWidgets('NightPassScreen pads grid identically for Mafia and Civilian',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService(await SharedPreferences.getInstance());

    // Render Mafia turn (seat 0).
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          home: NightPassScreen(
            state: _buildNightState(activeTurnIndex: 0),
            minDwellDuration: const Duration(seconds: 2),
          ),
        ),
      ),
    );
    final mafiaTiles =
        tester.widget<GridView>(find.byType(GridView)).semanticChildCount;

    // Render Civilian turn (seat 2).
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          home: NightPassScreen(
            state: _buildNightState(activeTurnIndex: 2),
            minDwellDuration: const Duration(seconds: 2),
          ),
        ),
      ),
    );
    final civTiles =
        tester.widget<GridView>(find.byType(GridView)).semanticChildCount;

    expect(mafiaTiles, 5);
    expect(civTiles, 5);
    // Dwell timer keeps Confirm button disabled initially.
    expect(find.textContaining('(2s)'), findsOneWidget);
    // Wait out dwell timer and verify neutral post-confirm step appears for Civilian.
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('Take No Action'));
    await tester.pump();
    await tester.tap(find.text('Confirm Choice'));
    await tester.pump();
    expect(find.text('NIGHT CHECK COMPLETE'), findsOneWidget);
    expect(find.text('Got it — Hide & Pass'), findsOneWidget);
  });

  testWidgets('JudgeScreen enforces dwell timer and identical grid count',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService(await SharedPreferences.getInstance());
    final state = _buildNightState(activeTurnIndex: 4).copyWith(
      phase: GamePhase.judgeTurn,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: MaterialApp(
          home: JudgeScreen(
            state: state,
            minDwellDuration: const Duration(seconds: 3),
          ),
        ),
      ),
    );

    expect(
      tester.widget<GridView>(find.byType(GridView)).semanticChildCount,
      5,
    );
    expect(find.text('Confirm Choice (3s)'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Confirm Choice'), findsOneWidget);
  });
}
