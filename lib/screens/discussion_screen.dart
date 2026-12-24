import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/game_state.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/countdown_timer.dart';
import '../widgets/player_roster_sheet.dart';

class DiscussionScreen extends ConsumerWidget {
  const DiscussionScreen({
    super.key,
    required this.state,
  });

  final GameState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final audio = ref.read(audioServiceProvider);

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('Day ${state.roundNumber} Discussion'),
          actions: [
            IconButton(
              tooltip: 'Living & Eliminated Roster',
              icon: const Icon(Icons.groups_outlined),
              onPressed: () => PlayerRosterSheet.show(
                context,
                state: state,
                onRemovePlayer: (id) =>
                    ref.read(gameProvider.notifier).removePlayerMidGame(id),
              ),
            ),
            PopupMenuButton<String>(
              color: AppColors.surfaceElevated,
              onSelected: (value) async {
                if (value == 'home') {
                  final ok = await ConfirmActionDialog.show(
                    context,
                    title: 'Return to Home?',
                    message:
                        'Your match is auto-saved. You can continue anytime via Quick Resume.',
                    confirmLabel: 'Save & Exit',
                  );
                  if (ok && context.mounted) context.go('/');
                } else if (value == 'abandon') {
                  final ok = await ConfirmActionDialog.show(
                    context,
                    title: 'End Match Early?',
                    message: 'This discards the current saved match.',
                    confirmLabel: 'End Match',
                    isDestructive: true,
                  );
                  if (ok && context.mounted) {
                    await ref.read(gameProvider.notifier).abandonMatch();
                    if (context.mounted) context.go('/');
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'home', child: Text('Save & Exit to Home')),
                PopupMenuItem(value: 'abandon', child: Text('End Match Early')),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  '${state.livingPlayers.length} Players Remaining',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const Spacer(),
                CountdownTimer(
                  timerState: state.timer,
                  fontSize: 64,
                  onWarning: () =>
                      audio.playPhaseBell(enabled: settings.soundEnabled),
                  onExpired: () =>
                      audio.playPhaseBell(enabled: settings.soundEnabled),
                ),
                const SizedBox(height: 12),
                Text(
                  state.timer.isRunning ? 'Debate openly' : 'Timer paused',
                  style: NoirTheme.displayHeading(
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(136, 48),
                      ),
                      onPressed: () => ref
                          .read(gameProvider.notifier)
                          .toggleDiscussionTimer(),
                      icon: Icon(
                        state.timer.isRunning ? Icons.pause : Icons.play_arrow,
                      ),
                      label: Text(state.timer.isRunning ? 'Pause' : 'Resume'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(116, 48),
                      ),
                      onPressed: () => ref
                          .read(gameProvider.notifier)
                          .extendDiscussionTimer(30),
                      icon: const Icon(Icons.add),
                      label: const Text('30s'),
                    ),
                  ],
                ),
                const Spacer(),
                ElevatedButton.icon(
                  icon: const Icon(Icons.how_to_vote_outlined),
                  label: const Text('Proceed to Voting'),
                  onPressed: () => ref.read(gameProvider.notifier).enterVoting(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
