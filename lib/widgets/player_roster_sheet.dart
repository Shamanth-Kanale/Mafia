import 'package:flutter/material.dart';

import '../models/game_state.dart';
import '../models/role.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';
import 'confirm_action_dialog.dart';

class PlayerRosterSheet extends StatelessWidget {
  const PlayerRosterSheet({
    super.key,
    required this.state,
    this.onRemovePlayer,
  });

  final GameState state;
  final void Function(String playerId)? onRemovePlayer;

  static Future<void> show(
    BuildContext context, {
    required GameState state,
    void Function(String playerId)? onRemovePlayer,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (_) => PlayerRosterSheet(
        state: state,
        onRemovePlayer: onRemovePlayer,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final living = state.players.where((p) => p.isAlive).toList();
    final dead = state.players.where((p) => !p.isAlive).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Players (${living.length} alive)',
                  style: NoirTheme.displayHeading(size: 22)),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final p in living)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.person,
                          color: AppColors.gold,
                        ),
                        title: Text(
                          p.name,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Alive',
                          style: TextStyle(color: AppColors.success),
                        ),
                        trailing: onRemovePlayer == null
                            ? null
                            : IconButton(
                                tooltip: 'Remove departed player',
                                icon: const Icon(
                                  Icons.person_remove_outlined,
                                  color: AppColors.crimsonText,
                                ),
                                onPressed: () async {
                                  final ok = await ConfirmActionDialog.show(
                                    context,
                                    title: 'Remove ${p.name}?',
                                    message:
                                        'Removes ${p.name} from the match immediately and re-checks win conditions.',
                                    confirmLabel: 'Remove',
                                    isDestructive: true,
                                  );
                                  if (ok && context.mounted) {
                                    Navigator.pop(context);
                                    onRemovePlayer!(p.id);
                                  }
                                },
                              ),
                      ),
                    if (dead.isNotEmpty) ...[
                      const Divider(height: 24),
                      const Text(
                        'ELIMINATED',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final p in dead)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.close,
                            color: AppColors.crimsonText,
                          ),
                          title: Text(
                            p.name,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          subtitle: Text(
                            state.config.revealRoleOnDeath
                                ? '${p.role.info.name} • ${p.isRemovedMidGame ? 'Left' : (p.eliminatedAtNight ? 'Night ${p.eliminatedOnRound}' : 'Day ${p.eliminatedOnRound}')}'
                                : (p.isRemovedMidGame
                                    ? 'Left match'
                                    : (p.eliminatedAtNight
                                        ? 'Eliminated Night ${p.eliminatedOnRound}'
                                        : 'Voted out Day ${p.eliminatedOnRound}')),
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
