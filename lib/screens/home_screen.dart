import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../providers/game_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';
import '../widgets/confirm_action_dialog.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeGame = ref.watch(gameProvider);
    final canResume = activeGame != null && activeGame.isResumable;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              const Spacer(),
              SvgPicture.asset(
                'assets/svg/card_back.svg',
                width: 96,
                height: 144,
              ),
              const SizedBox(height: 24),
              Text(
                'MAFIA',
                style: NoirTheme.displayHeading(
                  size: 46,
                  letterSpacing: 8,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'PASS & PLAY • NOIR EDITION',
                style: TextStyle(
                  color: AppColors.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '100% offline • One shared phone • Zero ads',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () async {
                  if (canResume) {
                    final discard = await ConfirmActionDialog.show(
                      context,
                      title: 'Start a New Match?',
                      message:
                          'You have a match in progress (Round ${activeGame.roundNumber}). Starting a new game replaces the saved match.',
                      confirmLabel: 'New Game',
                      isDestructive: true,
                    );
                    if (!discard) return;
                    await ref.read(gameProvider.notifier).abandonMatch();
                  }
                  if (context.mounted) context.push('/setup');
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('New Game'),
              ),
              if (canResume) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => context.go('/match'),
                  icon: const Icon(Icons.restore),
                  label: Text(
                    'Quick Resume • Round ${activeGame.roundNumber}',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () => context.push('/rules'),
                      icon: const Icon(Icons.menu_book_outlined,
                          color: AppColors.textMuted),
                      label: const Text(
                        'Rules',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () => context.push('/settings'),
                      icon: const Icon(Icons.settings_outlined,
                          color: AppColors.textMuted),
                      label: const Text(
                        'Settings',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
