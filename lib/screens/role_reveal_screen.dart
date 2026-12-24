import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/game_state.dart';
import '../models/role.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/role_card.dart';

class RoleRevealScreen extends ConsumerStatefulWidget {
  const RoleRevealScreen({
    super.key,
    required this.state,
  });

  final GameState state;

  @override
  ConsumerState<RoleRevealScreen> createState() => _RoleRevealScreenState();
}

class _RoleRevealScreenState extends ConsumerState<RoleRevealScreen> {
  bool _isPeeking = true;

  @override
  Widget build(BuildContext context) {
    final player = widget.state.activePlayer;
    if (player == null) return const SizedBox.shrink();

    final settings = ref.watch(settingsProvider);
    final releaseToHide = settings.releaseToHideEnabled;
    final teammateNames = player.roleInfo.seesTeammates
        ? widget.state.players
            .where((p) => p.id != player.id && p.team == Team.mafia)
            .map((p) => p.name)
            .toList()
        : const <String>[];

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.obsidian,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  player.name.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Keep your identity secret',
                  style: TextStyle(color: AppColors.gold, fontSize: 13),
                ),
                const Spacer(),
                if (releaseToHide)
                  Listener(
                    onPointerDown: (_) => setState(() => _isPeeking = true),
                    onPointerUp: (_) => setState(() => _isPeeking = false),
                    onPointerCancel: (_) => setState(() => _isPeeking = false),
                    child: _isPeeking
                        ? RoleCard(
                            role: player.role,
                            teammateNames: teammateNames,
                          )
                        : _hiddenShield(),
                  )
                else
                  RoleCard(
                    role: player.role,
                    teammateNames: teammateNames,
                  ),
                const Spacer(),
                if (releaseToHide)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Release-to-hide is on — hold the card to view.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ),
                ElevatedButton(
                  onPressed: () {
                    ref
                        .read(audioServiceProvider)
                        .playNeutralHaptic(enabled: settings.hapticsEnabled);
                    ref.read(gameProvider.notifier).confirmRoleViewed();
                  },
                  child: const Text('Got it — Hide & Pass'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hiddenShield() {
    return Container(
      constraints: const BoxConstraints(minHeight: 340, maxWidth: 320),
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.visibility_off, color: AppColors.gold, size: 44),
            SizedBox(height: 12),
            Text(
              'Hold here to reveal card',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
