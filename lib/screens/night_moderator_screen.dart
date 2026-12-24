import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../engine/game_engine.dart';
import '../engine/night_resolver.dart';
import '../models/game_state.dart';
import '../models/night_action.dart';
import '../models/player.dart';
import '../models/role.dart';
import '../providers/game_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/player_roster_sheet.dart';

/// Human Moderator Night checklist — wakes living roles in canonical order
/// and supports editing any step before resolving Night.
class NightModeratorScreen extends ConsumerStatefulWidget {
  const NightModeratorScreen({
    super.key,
    required this.state,
  });

  final GameState state;

  @override
  ConsumerState<NightModeratorScreen> createState() =>
      _NightModeratorScreenState();
}

class _NightModeratorScreenState extends ConsumerState<NightModeratorScreen> {
  final Map<String, String?> _selectedByActorId = {};

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final living = state.livingPlayers;
    final noKillN1 = state.config.noKillNightOne && state.roundNumber == 1;

    final bodyguards =
        living.where((p) => p.role == RoleId.bodyguard).toList();
    final mafia = living.where((p) => p.role == RoleId.mafia).toList();
    final doctors = living.where((p) => p.role == RoleId.doctor).toList();
    final vigilantes = living
        .where((p) => p.role == RoleId.vigilante && p.vigilanteAmmo > 0)
        .toList();
    final detectives =
        living.where((p) => p.role == RoleId.detective).toList();

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('Moderator • Night ${state.roundNumber}'),
          actions: [
            IconButton(
              tooltip: 'Roster',
              icon: const Icon(Icons.groups_outlined),
              onPressed: () => PlayerRosterSheet.show(
                context,
                state: state,
                onRemovePlayer: (id) =>
                    ref.read(gameProvider.notifier).removePlayerMidGame(id),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Tell everyone to close their eyes. Wake each role in order below and record their choice. You can edit any pick before resolving.',
                style: TextStyle(color: AppColors.textMuted, height: 1.4),
              ),
              const SizedBox(height: 16),
              for (final bg in bodyguards)
                _actorDropdown(
                  title: '1. Bodyguard (${bg.name})',
                  actor: bg,
                  targets: GameEngine.getAvailableTargets(state, bg),
                ),
              if (mafia.isNotEmpty)
                _mafiaDropdown(
                  title: noKillN1
                      ? '2. Mafia (No-Kill Night 1 active)'
                      : '2. Mafia (${mafia.map((m) => m.name).join(', ')})',
                  mafiaActor: mafia.first,
                  disabled: noKillN1,
                  targets: living.where((p) => p.team != Team.mafia).toList(),
                ),
              for (final doc in doctors)
                _actorDropdown(
                  title: '3. Doctor (${doc.name})',
                  actor: doc,
                  targets: GameEngine.getAvailableTargets(state, doc),
                ),
              for (final vig in vigilantes)
                _actorDropdown(
                  title: '4. Vigilante (${vig.name}) — Optional',
                  actor: vig,
                  targets: GameEngine.getAvailableTargets(state, vig),
                  noneLabel: 'Hold Fire',
                ),
              for (final det in detectives) ...[
                _actorDropdown(
                  title: '5. Detective (${det.name})',
                  actor: det,
                  targets: GameEngine.getAvailableTargets(state, det),
                ),
                if (_selectedByActorId[det.id] != null)
                  _detectiveHint(_selectedByActorId[det.id]!),
              ],
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.wb_twilight),
                label: const Text('Resolve Night & Start Day'),
                onPressed: () async {
                  final ok = await ConfirmActionDialog.show(
                    context,
                    title: 'Resolve Night ${state.roundNumber}?',
                    message:
                        'All recorded night actions will be resolved and Day ${state.roundNumber} will begin.',
                    confirmLabel: 'Resolve',
                  );
                  if (!ok) return;
                  final actions = <NightAction>[];
                  for (final bg in bodyguards) {
                    actions.add(NightAction(
                      actorId: bg.id,
                      type: NightActionType.bodyguardGuard,
                      nightNumber: state.roundNumber,
                      targetId: _selectedByActorId[bg.id],
                    ));
                  }
                  if (mafia.isNotEmpty && !noKillN1) {
                    actions.add(NightAction(
                      actorId: mafia.first.id,
                      type: NightActionType.mafiaKill,
                      nightNumber: state.roundNumber,
                      targetId: _selectedByActorId[mafia.first.id],
                    ));
                  }
                  for (final doc in doctors) {
                    actions.add(NightAction(
                      actorId: doc.id,
                      type: NightActionType.doctorSave,
                      nightNumber: state.roundNumber,
                      targetId: _selectedByActorId[doc.id],
                    ));
                  }
                  for (final vig in vigilantes) {
                    actions.add(NightAction(
                      actorId: vig.id,
                      type: NightActionType.vigilanteShoot,
                      nightNumber: state.roundNumber,
                      targetId: _selectedByActorId[vig.id],
                    ));
                  }
                  for (final det in detectives) {
                    actions.add(NightAction(
                      actorId: det.id,
                      type: NightActionType.detectiveInvestigate,
                      nightNumber: state.roundNumber,
                      targetId: _selectedByActorId[det.id],
                    ));
                  }
                  await ref
                      .read(gameProvider.notifier)
                      .submitModeratorNightActions(actions);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actorDropdown({
    required String title,
    required Player actor,
    required List<Player> targets,
    String noneLabel = 'No target / Skip',
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: NoirTheme.displayHeading(size: 20)),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: _selectedByActorId[actor.id],
                dropdownColor: AppColors.surfaceElevated,
                decoration: const InputDecoration(),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(noneLabel),
                  ),
                  for (final t in targets)
                    DropdownMenuItem<String?>(
                      value: t.id,
                      child: Text(t.id == actor.id ? '${t.name} (Self)' : t.name),
                    ),
                ],
                onChanged: (v) {
                  setState(() => _selectedByActorId[actor.id] = v);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mafiaDropdown({
    required String title,
    required Player mafiaActor,
    required bool disabled,
    required List<Player> targets,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: NoirTheme.displayHeading(
                  size: 20,
                  color: AppColors.crimsonText,
                ),
              ),
              const SizedBox(height: 10),
              if (disabled)
                const Text(
                  'Mafia cannot kill on Night 1.',
                  style: TextStyle(color: AppColors.textMuted),
                )
              else
                DropdownButtonFormField<String?>(
                  initialValue: _selectedByActorId[mafiaActor.id],
                  dropdownColor: AppColors.surfaceElevated,
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('No kill'),
                    ),
                    for (final t in targets)
                      DropdownMenuItem<String?>(
                        value: t.id,
                        child: Text(t.name),
                      ),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedByActorId[mafiaActor.id] = v);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detectiveHint(String targetId) {
    final target = widget.state.playerById(targetId);
    if (target == null) return const SizedBox.shrink();
    final isMafia = NightResolver.isPlayerMafiaForDetective(
      target: target,
      config: widget.state.config,
    );
    final color = isMafia ? AppColors.crimsonText : AppColors.success;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color),
        ),
        child: Text(
          'Signal to Detective: ${target.name} is ${isMafia ? 'MAFIA (thumbs down)' : 'NOT MAFIA (thumbs up)'}',
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
