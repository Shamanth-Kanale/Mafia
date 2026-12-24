import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/role.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rules & Roles')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _section(
              'How Pass & Play Works',
              'One phone is passed around the circle. Every private turn is locked behind a press-and-hold screen, and Night turns happen strictly in seating order with identical dummy turns for non-action roles so nobody can deduce who has what.',
            ),
            const SizedBox(height: 16),
            _section(
              'Win Conditions',
              '• Town wins when all Mafia are eliminated.\n'
              '• Mafia wins when living Mafia ≥ living non-Mafia (Solo roles like Jester count as non-Mafia).\n'
              '• Jester wins solo if voted out during the Day phase.',
            ),
            const SizedBox(height: 16),
            _section(
              'Night Resolution Order',
              '1. Bodyguard intercepts lethal night attacks (default: all kills).\n'
              '2. Doctor heals their chosen target.\n'
              '3. Detective receives Mafia vs. Not Mafia alignment immediately.\n'
              '4. Simultaneous Vigilante/Mafia kills resolve cleanly.',
            ),
            const SizedBox(height: 24),
            Text('Role Directory', style: NoirTheme.displayHeading(size: 22)),
            const SizedBox(height: 12),
            for (final role in RoleId.values) ...[
              _roleTile(role.info),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  Widget _section(String title, String body) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: NoirTheme.displayHeading(size: 20)),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleTile(RoleInfo info) {
    final color = info.team == Team.mafia
        ? AppColors.crimsonText
        : (info.team == Team.solo ? AppColors.warning : AppColors.gold);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            SvgPicture.asset(info.svgAsset, width: 52, height: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          info.name,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        info.team.name.toUpperCase(),
                        style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    info.shortObjective,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
