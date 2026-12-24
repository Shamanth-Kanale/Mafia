import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/game_event.dart';
import '../models/game_state.dart';
import '../models/role.dart';
import '../providers/game_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';
import '../widgets/event_timeline.dart';

class VictoryScreen extends ConsumerWidget {
  const VictoryScreen({
    super.key,
    required this.state,
  });

  final GameState state;

  String _headline() {
    final winners = state.winningFactions;
    if (winners.isEmpty) return 'Match Complete';
    return winners.map((w) {
      switch (w) {
        case WinningFaction.town:
          return 'TOWN WINS';
        case WinningFaction.mafia:
          return 'MAFIA WINS';
        case WinningFaction.jester:
          return 'JESTER WINS';
        case WinningFaction.draw:
          return 'MUTUAL DESTRUCTION';
      }
    }).join(' & ');
  }

  Color _accent() {
    if (state.winningFactions.contains(WinningFaction.jester)) {
      return AppColors.warning;
    }
    if (state.winningFactions.contains(WinningFaction.mafia)) {
      return AppColors.crimsonText;
    }
    return AppColors.gold;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saves = state.events
        .where((e) => e.type == GameEventType.nightSaved)
        .length;
    final kills = state.events
        .where((e) =>
            e.type == GameEventType.nightKill ||
            e.type == GameEventType.dayElimination ||
            e.type == GameEventType.vigilanteGuilt ||
            e.type == GameEventType.judgeExecuted ||
            e.type == GameEventType.judgeBackfired)
        .length;
    final accent = _accent();

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 12),
              Icon(Icons.emoji_events_outlined, size: 64, color: accent),
              const SizedBox(height: 12),
              Text(
                _headline(),
                style: NoirTheme.displayHeading(size: 32, color: accent),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Concluded after ${state.roundNumber} round${state.roundNumber == 1 ? '' : 's'}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  _statTile('Eliminations', '$kills'),
                  const SizedBox(width: 10),
                  _statTile('Doctor Saves', '$saves'),
                  const SizedBox(width: 10),
                  _statTile('Survivors', '${state.livingPlayers.length}'),
                ],
              ),
              const SizedBox(height: 22),
              Text('Full Role Reveal', style: NoirTheme.displayHeading(size: 20)),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < state.players.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          state.players[i].isAlive
                              ? Icons.check_circle_outline
                              : Icons.cancel_outlined,
                          color: state.players[i].isAlive
                              ? AppColors.success
                              : AppColors.crimsonText,
                        ),
                        title: Text(
                          state.players[i].name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          state.players[i].isAlive
                              ? 'Survived'
                              : (state.players[i].isRemovedMidGame
                                  ? 'Left match'
                                  : (state.players[i].eliminatedAtNight
                                      ? 'Night ${state.players[i].eliminatedOnRound}'
                                      : 'Day ${state.players[i].eliminatedOnRound}')),
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                        trailing: Text(
                          state.players[i].role.info.name,
                          style: TextStyle(
                            color: state.players[i].team == Team.mafia
                                ? AppColors.crimsonText
                                : (state.players[i].team == Team.solo
                                    ? AppColors.warning
                                    : AppColors.gold),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Card(
                child: ExpansionTile(
                  title: const Text(
                    'Match Timeline',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${state.events.length} logged events (including secret actions)',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: EventTimeline(events: state.events),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.replay),
                label: const Text('Play Again (Keep Players)'),
                onPressed: () async {
                  await ref.read(gameProvider.notifier).abandonMatch();
                  if (context.mounted) context.go('/setup');
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () async {
                  await ref.read(gameProvider.notifier).abandonMatch();
                  if (context.mounted) context.go('/');
                },
                child: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statTile(String label, String value) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Text(
                value,
                style: NoirTheme.displayHeading(size: 24, color: AppColors.gold),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
