import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../engine/balance_calculator.dart';
import '../models/game_config.dart';
import '../models/player_group.dart';
import '../providers/game_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final TextEditingController _nameController = TextEditingController();
  late List<String> _players;
  late GameConfig _config;
  bool _showHouseRules = false;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(storageServiceProvider).loadLastPlayers();
    _players = saved.length >= BalanceCalculator.minPlayers
        ? List<String>.from(saved)
        : ['Alice', 'Bob', 'Charlie', 'Dana', 'Eli'];
    _config = BalanceCalculator.recommendedConfig(_players.length);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _addPlayer() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) return;
    if (_players.length >= BalanceCalculator.maxPlayers) return;
    setState(() {
      _players.add(trimmed);
      _nameController.clear();
    });
  }

  void _applyRecommended() {
    setState(() {
      _config = BalanceCalculator.recommendedConfig(
        _players.length,
        mode: _config.mode,
      );
    });
  }

  Future<void> _saveCurrentGroup() async {
    final ctrl = TextEditingController();
    final groupName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Save Player Group'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 24,
          decoration: const InputDecoration(hintText: 'e.g., Roommates'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(90, 44)),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (groupName != null && groupName.isNotEmpty) {
      await ref.read(playerGroupsProvider.notifier).saveGroup(
            groupName,
            _players,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(playerGroupsProvider);
    final validation = BalanceCalculator.validateSetup(_players, _config);
    final civilianCount =
        (_players.length - _config.totalAssignedSpecialRoles).clamp(0, _players.length);

    return Scaffold(
      appBar: AppBar(title: const Text('Match Setup')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // DND reminder banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  Icon(Icons.do_not_disturb_on_outlined,
                      size: 18, color: AppColors.gold),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tip: Turn on Do Not Disturb so notifications don\'t interrupt private turns.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Mode selector
            Text('Night Mode', style: NoirTheme.displayHeading(size: 20)),
            const SizedBox(height: 10),
            SegmentedButton<GameMode>(
              segments: const [
                ButtonSegment(
                  value: GameMode.passAndPlay,
                  icon: Icon(Icons.phone_android),
                  label: Text('Pass & Play'),
                ),
                ButtonSegment(
                  value: GameMode.moderator,
                  icon: Icon(Icons.record_voice_over_outlined),
                  label: Text('Moderator'),
                ),
              ],
              selected: {_config.mode},
              onSelectionChanged: (set) {
                setState(() => _config = _config.copyWith(mode: set.first));
              },
            ),
            if (_config.mode == GameMode.moderator)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Do not add the Moderator to the player list below.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            const SizedBox(height: 20),

            // Players section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Players (${_players.length})',
                  style: NoirTheme.displayHeading(size: 20),
                ),
                TextButton.icon(
                  onPressed: _players.isEmpty ? null : _saveCurrentGroup,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Save Group'),
                ),
              ],
            ),
            if (groups.isNotEmpty) ...[
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: groups
                      .map((PlayerGroup g) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InputChip(
                              label: Text('${g.name} (${g.playerNames.length})'),
                              onPressed: () {
                                setState(() {
                                  _players = List<String>.from(g.playerNames);
                                  _config = BalanceCalculator.recommendedConfig(
                                    _players.length,
                                    mode: _config.mode,
                                  );
                                });
                              },
                              onDeleted: () => ref
                                  .read(playerGroupsProvider.notifier)
                                  .deleteGroup(g.id),
                            ),
                          ))
                      .toList(),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    maxLength: BalanceCalculator.maxPlayerNameLength,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addPlayer(),
                    decoration: const InputDecoration(
                      hintText: 'Enter player name',
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(76, 50),
                    ),
                    onPressed: _addPlayer,
                    child: const Text('Add'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Card(
              child: ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: true,
                itemCount: _players.length,
                onReorderItem: (oldIdx, newIdx) {
                  setState(() {
                    final item = _players.removeAt(oldIdx);
                    _players.insert(newIdx, item);
                  });
                },
                itemBuilder: (context, index) {
                  final name = _players[index];
                  return ListTile(
                    key: ValueKey('player_${index}_$name'),
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.surfaceElevated,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: AppColors.gold,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(name),
                    trailing: IconButton(
                      icon: const Icon(Icons.close,
                          color: AppColors.textMuted, size: 20),
                      onPressed: () {
                        setState(() => _players.removeAt(index));
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Roles
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Roles', style: NoirTheme.displayHeading(size: 20)),
                TextButton.icon(
                  onPressed: _applyRecommended,
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text('Recommended'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.groups_outlined, color: AppColors.gold, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$civilianCount unassigned player${civilianCount == 1 ? '' : 's'} automatically ${civilianCount == 1 ? 'becomes a Civilian' : 'become Civilians'}.',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: [
                  _roleCounter(
                    'Mafia',
                    _config.mafiaCount,
                    min: 1,
                    max: _players.isEmpty ? 1 : _players.length,
                    color: AppColors.crimsonText,
                    onChanged: (v) =>
                        setState(() => _config = _config.copyWith(mafiaCount: v)),
                  ),
                  const Divider(height: 1),
                  _roleCounter(
                    'Doctor',
                    _config.doctorCount,
                    max: 2,
                    onChanged: (v) =>
                        setState(() => _config = _config.copyWith(doctorCount: v)),
                  ),
                  const Divider(height: 1),
                  _roleCounter(
                    'Detective',
                    _config.detectiveCount,
                    max: 2,
                    onChanged: (v) => setState(
                        () => _config = _config.copyWith(detectiveCount: v)),
                  ),
                  const Divider(height: 1),
                  _roleCounter(
                    'Jester (Solo)',
                    _config.jesterCount,
                    max: 1,
                    color: AppColors.warning,
                    onChanged: (v) =>
                        setState(() => _config = _config.copyWith(jesterCount: v)),
                  ),
                  const Divider(height: 1),
                  _roleCounter(
                    'Vigilante',
                    _config.vigilanteCount,
                    max: 1,
                    onChanged: (v) => setState(
                        () => _config = _config.copyWith(vigilanteCount: v)),
                  ),
                  const Divider(height: 1),
                  _roleCounter(
                    'Bodyguard',
                    _config.bodyguardCount,
                    max: 1,
                    onChanged: (v) => setState(
                        () => _config = _config.copyWith(bodyguardCount: v)),
                  ),
                  const Divider(height: 1),
                  _roleCounter(
                    'Judge',
                    _config.judgeCount,
                    max: 1,
                    onChanged: (v) => setState(
                        () => _config = _config.copyWith(judgeCount: v)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Timers
            Text('Timers', style: NoirTheme.displayHeading(size: 20)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Discussion: ${_config.discussionSeconds ~/ 60}:${(_config.discussionSeconds % 60).toString().padLeft(2, '0')}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Slider(
                      min: 60,
                      max: 420,
                      divisions: 12,
                      value: _config.discussionSeconds.toDouble(),
                      activeColor: AppColors.gold,
                      onChanged: (v) => setState(
                        () => _config =
                            _config.copyWith(discussionSeconds: v.round()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Collapsible house rules
            Card(
              child: ExpansionTile(
                initiallyExpanded: _showHouseRules,
                onExpansionChanged: (v) => setState(() => _showHouseRules = v),
                title: const Text(
                  'House Rules',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Optional toggles & edge-case overrides',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                children: [
                  SwitchListTile(
                    title: const Text('Reveal Role on Death'),
                    value: _config.revealRoleOnDeath,
                    onChanged: (v) => setState(
                      () => _config = _config.copyWith(revealRoleOnDeath: v),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('No-Kill Night 1'),
                    value: _config.noKillNightOne,
                    onChanged: (v) => setState(
                      () => _config = _config.copyWith(noKillNightOne: v),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Day 1 No-Lynch'),
                    value: _config.dayOneNoLynch,
                    onChanged: (v) => setState(
                      () => _config = _config.copyWith(dayOneNoLynch: v),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Secret Ballot Day Voting'),
                    value: _config.votingStyle == VotingStyle.secretBallot,
                    onChanged: (v) => setState(
                      () => _config = _config.copyWith(
                        votingStyle: v
                            ? VotingStyle.secretBallot
                            : VotingStyle.openTally,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Continue After Jester Win'),
                    value: _config.continueAfterJesterWin,
                    onChanged: (v) => setState(
                      () => _config =
                          _config.copyWith(continueAfterJesterWin: v),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Vigilante Guilt on Town Kill'),
                    value: _config.vigilanteGuiltEnabled,
                    onChanged: (v) => setState(
                      () => _config =
                          _config.copyWith(vigilanteGuiltEnabled: v),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Doctor Can Consecutively Self-Save'),
                    value: _config.allowDoctorConsecutiveSelfSave,
                    onChanged: (v) => setState(
                      () => _config =
                          _config.copyWith(allowDoctorConsecutiveSelfSave: v),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Doctor-First Protection Order'),
                    subtitle: const Text(
                      'If on, Doctor saves target before Bodyguard sacrifices.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                    value: _config.nightProtectionOrder ==
                        NightProtectionOrder.doctorFirst,
                    onChanged: (v) => setState(
                      () => _config = _config.copyWith(
                        nightProtectionOrder: v
                            ? NightProtectionOrder.doctorFirst
                            : NightProtectionOrder.bodyguardFirst,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Enable Last Words Timer (30s)'),
                    value: _config.lastWordsEnabled,
                    onChanged: (v) => setState(
                      () => _config = _config.copyWith(lastWordsEnabled: v),
                    ),
                  ),
                ],
              ),
            ),

            if (!validation.isValid) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.crimsonFill.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.crimsonText),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: validation.errors
                      .map(
                        (e) => Text(
                          '• $e',
                          style: const TextStyle(
                            color: AppColors.crimsonText,
                            fontSize: 13,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: validation.isValid
                  ? () async {
                      await ref.read(gameProvider.notifier).startMatch(
                            playerNames: _players,
                            config: _config,
                          );
                      if (context.mounted) context.go('/match');
                    }
                  : null,
              icon: const Icon(Icons.style),
              label: const Text('Deal Roles & Start'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _roleCounter(
    String label,
    int count, {
    int min = 0,
    int max = 4,
    Color color = AppColors.gold,
    required ValueChanged<int> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: count > 0 ? AppColors.textPrimary : AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: count > min ? () => onChanged(count - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
            color: AppColors.textMuted,
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: count > 0 ? color : AppColors.textMuted,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            onPressed: count < max ? () => onChanged(count + 1) : null,
            icon: const Icon(Icons.add_circle_outline),
            color: color,
          ),
        ],
      ),
    );
  }
}
