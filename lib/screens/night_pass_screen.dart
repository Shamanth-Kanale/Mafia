import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../engine/game_engine.dart';
import '../engine/night_resolver.dart';
import '../models/game_state.dart';
import '../models/night_action.dart';
import '../models/player.dart';
import '../models/role.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';

/// Pass & Play Night Turn Screen.
/// Enforces seating-order iteration and IDENTICAL UI layout, grid count,
/// dwell timer, and 2-tap post-confirm flow for every role so observers
/// cannot deduce roles from screen glow, timing, grid height, or tap count.
class NightPassScreen extends ConsumerStatefulWidget {
  const NightPassScreen({
    super.key,
    required this.state,
    this.minDwellDuration = const Duration(seconds: 3),
  });

  final GameState state;
  final Duration minDwellDuration;

  @override
  ConsumerState<NightPassScreen> createState() => _NightPassScreenState();
}

class _NightPassScreenState extends ConsumerState<NightPassScreen> {
  String? _selectedTargetId;
  bool _holdFire = false;
  bool _showingPostConfirm = false;
  bool? _detectiveResultIsMafia;
  String? _confirmedTargetName;
  Timer? _dwellTimer;
  int _remainingDwellSeconds = 0;

  @override
  void initState() {
    super.initState();
    _startDwellTimer();
  }

  @override
  void dispose() {
    _dwellTimer?.cancel();
    super.dispose();
  }

  void _startDwellTimer() {
    _dwellTimer?.cancel();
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

  void _resetSelection() {
    _selectedTargetId = null;
    _holdFire = false;
    _showingPostConfirm = false;
    _detectiveResultIsMafia = null;
    _confirmedTargetName = null;
    _startDwellTimer();
  }

  @override
  void didUpdateWidget(covariant NightPassScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.activeTurnIndex != widget.state.activeTurnIndex ||
        oldWidget.state.roundNumber != widget.state.roundNumber) {
      _resetSelection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final actor = widget.state.activePlayer;
    if (actor == null) return const SizedBox.shrink();

    final settings = ref.watch(settingsProvider);
    final actionType = GameEngine.actionTypeForPlayer(
      actor,
      widget.state.config,
      widget.state.roundNumber,
    );
    final allLiving = widget.state.livingPlayers;
    final eligibleIds = GameEngine.getAvailableTargets(widget.state, actor)
        .map((p) => p.id)
        .toSet();
    final mafiaVotes = actor.roleInfo.seesTeammates
        ? GameEngine.getMafiaLiveVotes(widget.state)
        : const <String, String?>{};
    final isOptionalShot = actionType == NightActionType.vigilanteShoot;

    // Uniform 2nd step for ALL roles so tap count & transition timing match.
    if (_showingPostConfirm) {
      return _buildPostConfirmScreen(
        context: context,
        actor: actor,
        actionType: actionType,
        settings: settings,
      );
    }

    final promptText = actionType == NightActionType.dummyWatch
        ? 'Choose a player to keep watch over tonight.'
        : actor.roleInfo.nightPrompt;
    final buttonBaseLabel = actionType == NightActionType.dummyWatch
        ? 'Confirm Choice'
        : actor.roleInfo.nightActionLabel;
    final buttonLabel = _remainingDwellSeconds > 0
        ? '$buttonBaseLabel (${_remainingDwellSeconds}s)'
        : buttonBaseLabel;

    final canSubmit = _remainingDwellSeconds == 0 &&
        (_holdFire || _selectedTargetId != null || eligibleIds.isEmpty);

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
                          'NIGHT ${widget.state.roundNumber}',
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
                    SizedBox(
                      height: 76,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            actor.role == RoleId.villager ||
                                    actor.role == RoleId.jester ||
                                    actor.role == RoleId.judge
                                ? 'Night Check'
                                : actor.roleInfo.name,
                            style: NoirTheme.displayHeading(size: 28),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            promptText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Private Player Notebook (uniform height container)
                    _buildNotebook(actor, mafiaVotes),
                    const SizedBox(height: 12),

                    // Always render ALL living players so grid row count & height
                    // are 100% identical for Mafia, Detective, Doctor, and Civilians.
                    Expanded(
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 2.35,
                        ),
                        itemCount: allLiving.length,
                        itemBuilder: (context, idx) {
                          final target = allLiving[idx];
                          final isEligible = eligibleIds.contains(target.id);
                          final selected = isEligible &&
                              !_holdFire &&
                              _selectedTargetId == target.id;
                          final teammateCount = mafiaVotes.values
                              .where((id) => id == target.id)
                              .length;
                          final isSelf = target.id == actor.id;
                          final label =
                              isSelf ? '${target.name} (You)' : target.name;

                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: isEligible
                                ? () {
                                    setState(() {
                                      _holdFire = false;
                                      _selectedTargetId = target.id;
                                    });
                                  }
                                : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.surfaceElevated
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.gold
                                      : AppColors.border,
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      label,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: selected
                                            ? AppColors.gold
                                            : (isEligible
                                                ? AppColors.textPrimary
                                                : AppColors.textMuted
                                                    .withValues(alpha: 0.45)),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (teammateCount > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        // Muted neutral badge avoids bright crimson glare.
                                        color: AppColors.surfaceElevated,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: AppColors.goldDim,
                                        ),
                                      ),
                                      child: Text(
                                        '$teammateCount',
                                        style: const TextStyle(
                                          color: AppColors.gold,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Uniform secondary action slot keeps layout height identical
                    // across Vigilante and every other role.
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _holdFire = true;
                          _selectedTargetId = null;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _holdFire
                            ? AppColors.gold.withValues(alpha: 0.16)
                            : Colors.transparent,
                      ),
                      child: Text(
                        isOptionalShot
                            ? (_holdFire
                                ? 'Holding Fire (Selected)'
                                : 'Hold Fire (Save Bullet)')
                            : (_holdFire
                                ? 'No Action (Selected)'
                                : 'Take No Action'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: canSubmit
                          ? () {
                              ref.read(audioServiceProvider).playNeutralHaptic(
                                    enabled: settings.hapticsEnabled,
                                  );
                              final targetName =
                                  (_holdFire || _selectedTargetId == null)
                                      ? null
                                      : widget.state
                                          .playerById(_selectedTargetId!)
                                          ?.name;
                              bool? detectiveFlag;
                              if (actionType ==
                                      NightActionType.detectiveInvestigate &&
                                  !_holdFire &&
                                  _selectedTargetId != null) {
                                final target = widget.state
                                    .playerById(_selectedTargetId!)!;
                                detectiveFlag =
                                    NightResolver.isPlayerMafiaForDetective(
                                  target: target,
                                  config: widget.state.config,
                                );
                              }
                              setState(() {
                                _showingPostConfirm = true;
                                _confirmedTargetName = targetName;
                                _detectiveResultIsMafia = detectiveFlag;
                              });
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

  Widget _buildPostConfirmScreen({
    required BuildContext context,
    required Player actor,
    required NightActionType actionType,
    required dynamic settings,
  }) {
    final isDetectiveReport = _detectiveResultIsMafia != null;
    final statusText = isDetectiveReport
        ? (_detectiveResultIsMafia! ? 'MAFIA' : 'NOT MAFIA')
        : 'RECORDED';
    // Subdued accent colors minimize screen reflection in dark rooms.
    final accentColor = isDetectiveReport
        ? (_detectiveResultIsMafia! ? AppColors.crimsonText : AppColors.gold)
        : AppColors.gold;
    final displayTitle = _confirmedTargetName ?? 'No target selected';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.obsidian,
        body: Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'NIGHT CHECK COMPLETE',
                      style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isDetectiveReport
                                    ? Icons.badge_outlined
                                    : Icons.check_circle_outline,
                                size: 44,
                                color: accentColor,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                displayTitle,
                                style: NoirTheme.displayHeading(size: 26),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                statusText,
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () {
                        ref.read(audioServiceProvider).playNeutralHaptic(
                              enabled: settings.hapticsEnabled as bool,
                            );
                        ref
                            .read(gameProvider.notifier)
                            .submitPassAndPlayNightAction(
                              NightAction(
                                actorId: actor.id,
                                type: actionType,
                                nightNumber: widget.state.roundNumber,
                                targetId:
                                    _holdFire ? null : _selectedTargetId,
                              ),
                            );
                      },
                      child: const Text('Got it — Hide & Pass'),
                    ),
                  ],
                ),
              ),
            ),
            if (settings.dimNightScreen as bool)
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

  Widget _buildNotebook(Player actor, Map<String, String?> mafiaVotes) {
    final notes = <String>[];
    if (actor.role == RoleId.detective && actor.investigationResults.isNotEmpty) {
      for (final entry in actor.investigationResults.entries) {
        final targetName = widget.state.playerById(entry.key)?.name ?? '?';
        notes.add('$targetName: ${entry.value ? 'Mafia' : 'Not Mafia'}');
      }
    } else if (actor.roleInfo.seesTeammates) {
      final mates = widget.state.players
          .where((p) => p.id != actor.id && p.team == Team.mafia && p.isAlive)
          .map((p) {
            final pickId = mafiaVotes[p.id];
            final pickName = pickId == null
                ? 'pending'
                : (widget.state.playerById(pickId)?.name ?? '?');
            return '${p.name} ($pickName)';
          })
          .toList();
      if (mates.isNotEmpty) {
        notes.add('Teammates: ${mates.join(', ')}');
      }
      if (widget.state.config.noKillNightOne && widget.state.roundNumber == 1) {
        notes.add('No-Kill Night 1 rule active.');
      }
    } else if ((actor.role == RoleId.doctor || actor.role == RoleId.bodyguard) &&
        actor.lastProtectedTargetId != null) {
      final last =
          widget.state.playerById(actor.lastProtectedTargetId!)?.name ?? '?';
      notes.add('Last night: $last (cannot repeat unless allowed)');
    } else if (actor.role == RoleId.vigilante) {
      notes.add('Ammo remaining: ${actor.vigilanteAmmo}');
    } else {
      notes.add('All living players complete this screen before dawn.');
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.note_alt_outlined, size: 16, color: AppColors.gold),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              notes.join(' • '),
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
