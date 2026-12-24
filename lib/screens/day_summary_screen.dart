import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/game_state.dart';
import '../models/role.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';

class DaySummaryScreen extends ConsumerWidget {
  const DaySummaryScreen({
    super.key,
    required this.state,
  });

  final GameState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = state.lastNightResult;
    final killedIds = result?.killedPlayerIds ?? const [];
    final killed = killedIds
        .map((id) => state.playerById(id))
        .whereType<dynamic>()
        .toList();
    final settings = ref.watch(settingsProvider);

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  'DAWN • DAY ${state.roundNumber}',
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.0,
                  ),
                ),
                const Spacer(),
                Icon(
                  killed.isEmpty
                      ? Icons.wb_sunny_outlined
                      : Icons.warning_amber_rounded,
                  size: 64,
                  color: killed.isEmpty ? AppColors.gold : AppColors.crimsonText,
                ),
                const SizedBox(height: 18),
                Text(
                  killed.isEmpty
                      ? 'No One Died Last Night'
                      : (killed.length == 1
                          ? '${killed.first.name} Was Eliminated'
                          : '${killed.length} Players Were Eliminated'),
                  style: NoirTheme.displayHeading(size: 30),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  result?.flavorLine ?? 'Morning arrives across the city.',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 15,
                    fontStyle: FontStyle.italic,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (killed.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  for (final p in killed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: ListTile(
                          leading: const Icon(Icons.close,
                              color: AppColors.crimsonText),
                          title: Text(
                            p.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            state.config.revealRoleOnDeath
                                ? 'Role: ${(p.role as RoleId).info.name}'
                                : 'Role kept hidden',
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      ),
                    ),
                ],
                const Spacer(),
                ElevatedButton(
                  onPressed: () {
                    ref
                        .read(audioServiceProvider)
                        .playPhaseBell(enabled: settings.soundEnabled);
                    ref.read(gameProvider.notifier).proceedFromDaySummary();
                  },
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
