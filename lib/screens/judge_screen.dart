import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../engine/game_engine.dart';
import '../models/game_config.dart';
import '../models/game_state.dart';
import '../models/player.dart';
import '../models/role.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';
import '../widgets/confirm_action_dialog.dart';

/// Handles the post-vote Judge decision (both Pass & Play anti-leak turns
/// and Moderator direct selection) plus the public verdict screen.
class JudgeScreen extends ConsumerStatefulWidget {
  const JudgeScreen({
    super.key,
    required this.state,
    this.minDwellDuration = const Duration(seconds: 3),
  });

  final GameState state;
  final Duration minDwellDuration;

  @override
  ConsumerState<JudgeScreen> createState() => _JudgeScreenState();
}

class _JudgeScreenState extends ConsumerState<JudgeScreen> {
  String? _selectedTargetId;
  bool _takeNoAction = false;
  Timer? _dwellTimer;
  int _remainingDwellSeconds = 0;

  @override
  void initState() {
    super.initState();
    _startDwellIfNeeded();
  }

  @override
  void dispose() {
    _dwellTimer?.cancel();
    super.dispose();
  }

  void _startDwellIfNeeded() {
    _dwellTimer?.cancel();
    if (widget.state.phase != GamePhase.judgeTurn ||
        widget.state.config.mode != GameMode.passAndPlay) {
      _remainingDwellSeconds = 0;
      return;
    }
    final seconds = widget.minDwellDuration.inSeconds;
    _remainingDwellSeconds = seconds;
    if (seconds <= 0) return;
    _dwellTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingDwellSeconds <= 1) {
        timer.cancel();
        setState(() => _remainingDwellSeconds = 0);
      } else {
        setState(() => _remainingDwellSeconds--);
      }
    });
  }

  @override
  void didUpdateWidget(covariant JudgeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.phase != widget.state.phase ||
        oldWidget.state.activeTurnIndex != widget.state.activeTurnIndex ||
        oldWidget.state.roundNumber != widget.state.roundNumber) {
      _selectedTargetId = null;
      _takeNoAction = false;
      _startDwellIfNeeded();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    if (state.phase == GamePhase.judgeResult) {
      return _buildVerdictResult(context, state);
    }

    if (state.config.mode == GameMode.moderator) {
      return _buildModeratorTurn(context, state);
    }
    return _buildPassAndPlayTurn(context, state);
  }

  Widget _buildPassAndPlayTurn(BuildContext context, GameState state) {
    final actor = state.activePlayer;
    if (actor == null) return const SizedBox.shrink();

    final settings = ref.watch(settingsProvider);
    final isUnusedJudge = actor.role == RoleId.judge && !actor.judgeAbilityUsed;
    final allLiving = state.livingPlayers;
    final canSubmit = _remainingDwellSeconds == 0 &&
        (_takeNoAction || _selectedTargetId != null || allLiving.length <= 1);
    final buttonLabel = _remainingDwellSeconds > 0
        ? 'Confirm Choice (${_remainingDwellSeconds}s)'
        : 'Confirm Choice';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.obsidian,
        body: Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'DAY ${state.roundNumber} CHECK',
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.8,
                          ),
                        ),
                        Text(
                          actor.name,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Fixed height ensures target grid starts at the exact same
                    // position for both the Judge and non-Judge dummy turns.
                    SizedBox(
                      height: 108,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isUnusedJudge ? 'Judge Verdict' : 'Post-Vote Check',
                            style: NoirTheme.displayHeading(size: 28),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isUnusedJudge
                                ? 'Once per game: pass judgment on a player. If they are Mafia, they are eliminated and you stay hidden. If wrong, you are eliminated.'
                                : 'Complete this neutral post-vote check so every player takes the same turn. Select any player or tap Take No Action.',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: _buildTargetGrid(
                        players: allLiving,
                        selfId: actor.id,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _takeNoAction = true;
                          _selectedTargetId = null;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _takeNoAction
                            ? AppColors.gold.withValues(alpha: 0.16)
                            : Colors.transparent,
                      ),
                      child: Text(
                        _takeNoAction
                            ? 'Take No Action (Selected)'
                            : 'Take No Action',
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: canSubmit
                          ? () {
                              ref
                                  .read(audioServiceProvider)
                                  .playNeutralHaptic(
                                    enabled: settings.hapticsEnabled,
                                  );
                              ref
                                  .read(gameProvider.notifier)
                                  .submitPassAndPlayJudgeChoice(
                                    actorId: actor.id,
                                    targetId: _takeNoAction
                                        ? null
                                        : (isUnusedJudge
                                            ? _selectedTargetId
                                            : null),
                                  );
                            }
                          : null,
                      child: Text(buttonLabel),
                    ),
                  ],
                ),
              ),
            ),
            if (settings.dimNightScreen)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.28),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeratorTurn(BuildContext context, GameState state) {
    final judge = GameEngine.activeUnusedJudge(state);
    if (judge == null) return const SizedBox.shrink();

    final targets = state.livingPlayers.where((p) => p.id != judge.id).toList();
    final canSubmit = _takeNoAction || _selectedTargetId != null;

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('Moderator • Judge (Day ${state.roundNumber})'),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ask everyone to close their eyes. Silently ask ${judge.name} (Judge) whether they want to use their one-time verdict.',
                  style: const TextStyle(color: AppColors.textMuted, height: 1.4),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _buildTargetGrid(
                    players: targets,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _takeNoAction = true;
                      _selectedTargetId = null;
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: _takeNoAction
                        ? AppColors.gold.withValues(alpha: 0.16)
                        : Colors.transparent,
                  ),
                  child: Text(
                    _takeNoAction
                        ? 'Take No Action (Selected)'
                        : 'Take No Action (Save Ability)',
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: canSubmit
                      ? () async {
                          final ok = await ConfirmActionDialog.show(
                            context,
                            title: 'Confirm Judge Decision?',
                            message: _takeNoAction
                                ? 'Judge saves their ability and night will begin.'
                                : 'Pass judgment on the selected player. This ability can only be used once.',
                            confirmLabel: 'Confirm',
                          );
                          if (!ok) return;
                          await ref
                              .read(gameProvider.notifier)
                              .submitModeratorJudgeChoice(
                                judgeId: judge.id,
                                targetId:
                                    _takeNoAction ? null : _selectedTargetId,
                              );
                        }
                      : null,
                  child: const Text('Confirm Choice'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTargetGrid({
    required List<Player> players,
    String? selfId,
  }) {
    if (players.isEmpty) {
      return const Center(
        child: Text(
          'No other living players available.',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.35,
      ),
      itemCount: players.length,
      itemBuilder: (context, idx) {
        final target = players[idx];
        final isSelf = selfId != null && target.id == selfId;
        final isEligible = !isSelf;
        final selected =
            isEligible && !_takeNoAction && _selectedTargetId == target.id;
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: isEligible
              ? () {
                  setState(() {
                    _takeNoAction = false;
                    _selectedTargetId = target.id;
                  });
                }
              : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.surfaceElevated : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.gold : AppColors.border,
                width: selected ? 2 : 1,
              ),
            ),
            alignment: Alignment.centerLeft,
            child: Text(
              isSelf ? '${target.name} (You)' : target.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected
                    ? AppColors.gold
                    : (isEligible
                        ? AppColors.textPrimary
                        : AppColors.textMuted.withValues(alpha: 0.45)),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVerdictResult(BuildContext context, GameState state) {
    final judgeState = state.judge;
    final eliminated = judgeState.eliminatedPlayerId == null
        ? null
        : state.playerById(judgeState.eliminatedPlayerId!);
    final chosenTarget = judgeState.chosenTargetId == null
        ? null
        : state.playerById(judgeState.chosenTargetId!);
    final isCorrect = judgeState.wasCorrect;

    final title = isCorrect
        ? 'The Judge Ruled Guilty!'
        : 'Wrong Verdict — Judge Eliminated!';
    final subtitle = isCorrect
        ? '${eliminated?.name ?? 'The target'} was Mafia and has been eliminated.\nThe Judge\'s identity remains hidden.'
        : '${chosenTarget?.name ?? 'The target'} was not Mafia.\n${eliminated?.name ?? 'The Judge'} (Judge) has been eliminated instead.';

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  'DAY ${state.roundNumber} JUDGMENT',
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.0,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.gavel,
                  size: 64,
                  color: isCorrect ? AppColors.gold : AppColors.crimsonText,
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: NoirTheme.displayHeading(size: 28),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 15,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (eliminated != null && state.config.revealRoleOnDeath && isCorrect) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Role: ${eliminated.role.info.name}',
                    style: const TextStyle(
                      color: AppColors.crimsonText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const Spacer(),
                ElevatedButton(
                  onPressed: () =>
                      ref.read(gameProvider.notifier).proceedFromJudgeResult(),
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
