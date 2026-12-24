import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'models/game_state.dart';
import 'providers/game_provider.dart';
import 'screens/day_summary_screen.dart';
import 'screens/discussion_screen.dart';
import 'screens/handoff_screen.dart';
import 'screens/home_screen.dart';
import 'screens/judge_screen.dart';
import 'screens/night_moderator_screen.dart';
import 'screens/night_pass_screen.dart';
import 'screens/role_reveal_screen.dart';
import 'screens/rules_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/victory_screen.dart';
import 'screens/voting_screen.dart';
import 'theme/noir_theme.dart';
import 'widgets/privacy_blur_overlay.dart';

final _routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        path: '/setup',
        builder: (_, __) => const SetupScreen(),
      ),
      GoRoute(
        path: '/rules',
        builder: (_, __) => const RulesScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/match',
        builder: (_, __) => const _ActiveMatchHost(),
      ),
    ],
  );
});

class MafiaApp extends ConsumerWidget {
  const MafiaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(_routerProvider);
    final activeGame = ref.watch(gameProvider);
    final shouldShield = activeGame != null &&
        (activeGame.phase == GamePhase.roleReveal ||
            activeGame.phase == GamePhase.nightPassTurn ||
            activeGame.phase == GamePhase.judgeTurn ||
            activeGame.phase == GamePhase.nightModerator);

    return MaterialApp.router(
      title: 'Mafia — Pass & Play',
      debugShowCheckedModeBanner: false,
      theme: NoirTheme.build(),
      routerConfig: router,
      builder: (context, child) => PrivacyBlurOverlay(
        shouldShield: shouldShield,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}

/// Renders the exact screen matching [GameState.phase], preventing back-button
/// peeks and route/state drift.
class _ActiveMatchHost extends ConsumerWidget {
  const _ActiveMatchHost();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameProvider);
    if (state == null) {
      return const HomeScreen();
    }

    switch (state.phase) {
      case GamePhase.setup:
        return const SetupScreen();
      case GamePhase.roleDealHandoff:
        final p = state.activePlayer;
        if (p == null) return const HomeScreen();
        return HandoffScreen(
          playerName: p.name,
          stepLabel: 'Role Deal • ${state.activeTurnIndex + 1}/${state.players.length}',
          actionLabel: 'Hold to Reveal Role',
          onUnlock: () => ref.read(gameProvider.notifier).revealCurrentRole(),
        );
      case GamePhase.roleReveal:
        return RoleRevealScreen(state: state);
      case GamePhase.nightPassHandoff:
        final p = state.activePlayer;
        if (p == null) return const HomeScreen();
        return HandoffScreen(
          playerName: p.name,
          stepLabel:
              'Night ${state.roundNumber} • ${state.activeTurnIndex + 1}/${state.livingPlayers.length}',
          actionLabel: 'Hold for Night Turn',
          onUnlock: () => ref.read(gameProvider.notifier).unlockNightPassTurn(),
        );
      case GamePhase.nightPassTurn:
        return NightPassScreen(state: state);
      case GamePhase.nightModerator:
        return NightModeratorScreen(state: state);
      case GamePhase.daySummary:
        return DaySummaryScreen(state: state);
      case GamePhase.discussion:
        return DiscussionScreen(state: state);
      case GamePhase.voting:
      case GamePhase.revote:
      case GamePhase.eliminationResult:
        return VotingScreen(state: state);
      case GamePhase.judgeHandoff:
        final p = state.activePlayer;
        if (p == null) return const HomeScreen();
        return HandoffScreen(
          playerName: p.name,
          stepLabel:
              'Day ${state.roundNumber} Check • ${state.activeTurnIndex + 1}/${state.livingPlayers.length}',
          actionLabel: 'Hold for Check',
          onUnlock: () => ref.read(gameProvider.notifier).unlockJudgeTurn(),
        );
      case GamePhase.judgeTurn:
      case GamePhase.judgeResult:
        return JudgeScreen(state: state);
      case GamePhase.victory:
        return VictoryScreen(state: state);
    }
  }
}
