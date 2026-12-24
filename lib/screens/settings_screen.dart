import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Neutral Sound Cues'),
                    subtitle: const Text(
                      'Subtle bell/click cues on phase changes (never differs by role).',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    value: settings.soundEnabled,
                    activeTrackColor: AppColors.gold,
                    onChanged: (_) => notifier.toggleSound(),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Haptic Feedback'),
                    subtitle: const Text(
                      'Identical light vibration on hold & reveal for all roles.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    value: settings.hapticsEnabled,
                    activeTrackColor: AppColors.gold,
                    onChanged: (_) => notifier.toggleHaptics(),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Release-to-Hide Role Card'),
                    subtitle: const Text(
                      'Extra anti-peek mode: automatically hide private role cards if you let go.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    value: settings.releaseToHideEnabled,
                    activeTrackColor: AppColors.gold,
                    onChanged: (_) => notifier.toggleReleaseToHide(),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Dim Night Turns'),
                    subtitle: const Text(
                      'Applies a soft dark veil on private turns to reduce face glare.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    value: settings.dimNightScreen,
                    activeTrackColor: AppColors.gold,
                    onChanged: (_) => notifier.toggleDimNightScreen(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Privacy Guarantee',
                        style: NoirTheme.displayHeading(size: 20)),
                    const SizedBox(height: 8),
                    const Text(
                      'This game runs 100% locally on your device. No internet access, no accounts, no ads, no analytics, and no tracking.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
