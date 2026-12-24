import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/game_config.dart';
import '../models/game_state.dart';
import '../models/role.dart';
import '../providers/game_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/countdown_timer.dart';
import 'handoff_screen.dart';

class VotingScreen extends ConsumerStatefulWidget {
  const VotingScreen({
    super.key,
    required this.state,
  });

  final GameState state;

  @override
  ConsumerState<VotingScreen> createState() => _VotingScreenState();
}

class _VotingScreenState extends ConsumerState<VotingScreen> {
  final Map<String, int> _tallies = {};
  int _skipVotes = 0;
  bool _secretUnlocked = false;
  String? _secretPick;
  bool _secretSkip = false;

  @override
  void didUpdateWidget(covariant VotingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.phase != widget.state.phase ||
        oldWidget.state.voting.isRunoff != widget.state.voting.isRunoff) {
      _tallies.clear();
      _skipVotes = 0;
      _secretUnlocked = false;
      _secretPick = null;
      _secretSkip = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final candidates = state.voting.isRunoff
        ? state.livingPlayers
            .where((p) => state.voting.runoffCandidateIds.contains(p.id))
            .toList()
        : state.livingPlayers;

    if (state.phase == GamePhase.eliminationResult) {
      return _buildEliminationResult(context, state);
    }

    if (state.config.votingStyle == VotingStyle.secretBallot) {
      return _buildSecretBallot(context, state, candidates);
    }

    final totalVotes =
        _tallies.values.fold<int>(0, (sum, v) => sum + v) + _skipVotes;

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(
            state.voting.isRunoff
                ? 'Runoff Revote'
                : 'Day ${state.roundNumber} Vote',
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  state.voting.isRunoff
                      ? 'Tie detected! Re-vote only among the tied candidates.'
                      : 'Record verbal votes below. Tap + or − to adjust tallies.',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView(
                    children: [
                      for (final p in candidates)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    color: AppColors.textMuted,
                                    onPressed: (_tallies[p.id] ?? 0) > 0
                                        ? () => setState(() {
                                              _tallies[p.id] =
                                                  (_tallies[p.id] ?? 0) - 1;
                                            })
                                        : null,
                                  ),
                                  SizedBox(
                                    width: 28,
                                    child: Text(
                                      '${_tallies[p.id] ?? 0}',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.gold,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    color: AppColors.crimsonText,
                                    onPressed: () => setState(() {
                                      _tallies[p.id] =
                                          (_tallies[p.id] ?? 0) + 1;
                                    }),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (state.config.skipVoteEnabled)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Skip Vote',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: _skipVotes > 0
                                      ? () => setState(() => _skipVotes--)
                                      : null,
                                ),
                                SizedBox(
                                  width: 28,
                                  child: Text(
                                    '$_skipVotes',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  color: AppColors.gold,
                                  onPressed: () => setState(() => _skipVotes++),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Votes recorded: $totalVotes / ${state.livingPlayers.length}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () async {
                    final ok = await ConfirmActionDialog.show(
                      context,
                      title: 'Finalize Vote?',
                      message: 'Confirm the vote tally to resolve today\'s decision.',
                      confirmLabel: 'Finalize',
                    );
                    if (!ok) return;
                    await ref.read(gameProvider.notifier).submitOpenVoteTally(
                          tallies: Map<String, int>.from(_tallies),
                          skipVotes: _skipVotes,
                        );
                  },
                  child: const Text('Finalize Vote'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSecretBallot(
    BuildContext context,
    GameState state,
    List<dynamic> candidates,
  ) {
    final living = state.livingPlayers;
    final idx = state.voting.secretVoterIndex.clamp(0, living.length - 1);
    final voter = living[idx];

    if (!_secretUnlocked) {
      return HandoffScreen(
        playerName: voter.name,
        stepLabel: state.voting.isRunoff ? 'Secret Revote' : 'Secret Ballot',
        actionLabel: 'Hold to Vote',
        onUnlock: () => setState(() {
          _secretUnlocked = true;
          _secretPick = null;
          _secretSkip = false;
        }),
      );
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('Secret Ballot • ${voter.name}'),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      for (final p in candidates)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            tileColor: _secretPick == p.id
                                ? AppColors.surfaceElevated
                                : AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: _secretPick == p.id
                                    ? AppColors.gold
                                    : AppColors.border,
                              ),
                            ),
                            title: Text(p.name),
                            onTap: () => setState(() {
                              _secretPick = p.id;
                              _secretSkip = false;
                            }),
                          ),
                        ),
                      if (state.config.skipVoteEnabled)
                        ListTile(
                          tileColor: _secretSkip
                              ? AppColors.surfaceElevated
                              : AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: _secretSkip
                                  ? AppColors.gold
                                  : AppColors.border,
                            ),
                          ),
                          title: const Text('Skip Vote'),
                          onTap: () => setState(() {
                            _secretSkip = true;
                            _secretPick = null;
                          }),
                        ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: (_secretPick != null || _secretSkip)
                      ? () async {
                          final targetId = _secretSkip ? null : _secretPick;
                          setState(() => _secretUnlocked = false);
                          await ref
                              .read(gameProvider.notifier)
                              .submitSecretBallot(
                                voterId: voter.id,
                                targetId: targetId,
                              );
                        }
                      : null,
                  child: const Text('Cast Secret Vote'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEliminationResult(BuildContext context, GameState state) {
    final eliminatedId = state.voting.lastEliminatedPlayerId;
    final eliminated =
        eliminatedId == null ? null : state.playerById(eliminatedId);
    final isSkip = state.voting.lastOutcomeWasSkip;
    final isTie = state.voting.lastOutcomeWasTie;

    final title = eliminated != null
        ? '${eliminated.name} Was Voted Out'
        : (isTie ? 'Vote Tied — No Elimination' : 'No One Was Eliminated');

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  'DAY ${state.roundNumber} VERDICT',
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.0,
                  ),
                ),
                const Spacer(),
                Icon(
                  eliminated != null ? Icons.gavel : Icons.balance,
                  size: 64,
                  color: eliminated != null
                      ? AppColors.crimsonText
                      : AppColors.gold,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: NoirTheme.displayHeading(size: 30),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                if (eliminated != null)
                  Text(
                    state.config.revealRoleOnDeath
                        ? 'Role: ${eliminated.role.info.name}'
                        : 'Role kept hidden',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 16,
                    ),
                  )
                else if (isSkip)
                  const Text(
                    'The town chose caution today.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                if (eliminated != null && state.config.lastWordsEnabled) ...[
                  const SizedBox(height: 28),
                  const Text(
                    'LAST WORDS',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  CountdownTimer(timerState: state.timer, fontSize: 42),
                ],
                const Spacer(),
                ElevatedButton(
                  onPressed: () => ref
                      .read(gameProvider.notifier)
                      .proceedFromEliminationResult(),
                  child: const Text('Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
