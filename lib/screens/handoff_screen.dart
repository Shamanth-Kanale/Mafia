import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';
import '../widgets/hold_to_reveal.dart';

/// Neutral press-and-hold privacy gate shown between every private turn.
class HandoffScreen extends ConsumerWidget {
  const HandoffScreen({
    super.key,
    required this.playerName,
    required this.stepLabel,
    required this.actionLabel,
    required this.onUnlock,
  });

  final String playerName;
  final String stepLabel;
  final String actionLabel;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final audio = ref.read(audioServiceProvider);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.obsidian,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              children: [
                Text(
                  stepLabel.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.0,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.lock_outline,
                  color: AppColors.textMuted,
                  size: 36,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pass the phone to',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  playerName,
                  style: NoirTheme.displayHeading(size: 38),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'Are you $playerName?',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                HoldToReveal(
                  label: actionLabel,
                  onHoldStart: () => audio.playNeutralHaptic(
                    enabled: settings.hapticsEnabled,
                  ),
                  onCompleted: () {
                    audio.playRevealHaptic(enabled: settings.hapticsEnabled);
                    onUnlock();
                  },
                ),
                const SizedBox(height: 20),
                const Text(
                  'Press and hold to prevent accidental peeks',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
