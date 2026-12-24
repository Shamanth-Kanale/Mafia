import 'package:flutter/material.dart';

import '../models/game_event.dart';
import '../theme/app_colors.dart';

class EventTimeline extends StatelessWidget {
  const EventTimeline({
    super.key,
    required this.events,
  });

  final List<GameEvent> events;

  IconData _iconFor(GameEventType type) {
    switch (type) {
      case GameEventType.gameStarted:
        return Icons.play_arrow_rounded;
      case GameEventType.nightPeaceful:
        return Icons.nights_stay_outlined;
      case GameEventType.nightKill:
        return Icons.gps_fixed;
      case GameEventType.nightSaved:
        return Icons.medical_services_outlined;
      case GameEventType.bodyguardSacrifice:
        return Icons.shield_outlined;
      case GameEventType.vigilanteShot:
      case GameEventType.vigilanteGuilt:
        return Icons.adjust;
      case GameEventType.investigation:
        return Icons.search;
      case GameEventType.dayElimination:
      case GameEventType.judgeExecuted:
      case GameEventType.judgeBackfired:
        return Icons.gavel;
      case GameEventType.daySkip:
      case GameEventType.dayTieNoKill:
        return Icons.balance;
      case GameEventType.playerRemoved:
        return Icons.person_off_outlined;
      case GameEventType.jesterWon:
        return Icons.celebration_outlined;
      case GameEventType.gameEnded:
        return Icons.emoji_events_outlined;
    }
  }

  Color _colorFor(GameEventType type) {
    switch (type) {
      case GameEventType.nightKill:
      case GameEventType.dayElimination:
      case GameEventType.vigilanteGuilt:
      case GameEventType.judgeBackfired:
        return AppColors.crimsonText;
      case GameEventType.judgeExecuted:
        return AppColors.gold;
      case GameEventType.nightSaved:
      case GameEventType.bodyguardSacrifice:
        return AppColors.success;
      case GameEventType.jesterWon:
      case GameEventType.gameEnded:
        return AppColors.gold;
      default:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: events.length,
      separatorBuilder: (_, __) => const Divider(height: 16),
      itemBuilder: (context, index) {
        final evt = events[index];
        final color = _colorFor(evt.type);
        final label = evt.isNight
            ? 'Night ${evt.roundNumber}'
            : 'Day ${evt.roundNumber}';
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_iconFor(evt.type), size: 20, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    evt.description,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
