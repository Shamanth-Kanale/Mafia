import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../engine/game_engine.dart';
import '../models/game_config.dart';
import '../models/game_state.dart';
import '../models/night_action.dart';
import '../models/player_group.dart';
import '../services/audio_service.dart';
import '../services/privacy_service.dart';
import 'settings_provider.dart';

final audioServiceProvider = Provider<AudioService>((_) => const AudioService());
final privacyServiceProvider =
    Provider<PrivacyService>((_) => const PrivacyService());

class PlayerGroupsNotifier extends Notifier<List<PlayerGroup>> {
  @override
  List<PlayerGroup> build() {
    return ref.read(storageServiceProvider).loadPlayerGroups();
  }

  Future<void> saveGroup(String name, List<String> playerNames) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || playerNames.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final existingIdx = state.indexWhere(
      (g) => g.name.toLowerCase() == trimmed.toLowerCase(),
    );
    final updated = List<PlayerGroup>.from(state);
    if (existingIdx >= 0) {
      updated[existingIdx] = updated[existingIdx].copyWith(
        name: trimmed,
        playerNames: List<String>.from(playerNames),
        updatedAtMs: now,
      );
    } else {
      updated.add(
        PlayerGroup(
          id: 'grp_$now',
          name: trimmed,
          playerNames: List<String>.from(playerNames),
          updatedAtMs: now,
        ),
      );
    }
    state = updated;
    await ref.read(storageServiceProvider).savePlayerGroups(updated);
  }

  Future<void> deleteGroup(String id) async {
    final updated = state.where((g) => g.id != id).toList();
    state = updated;
    await ref.read(storageServiceProvider).savePlayerGroups(updated);
  }
}

final playerGroupsProvider =
    NotifierProvider<PlayerGroupsNotifier, List<PlayerGroup>>(
  PlayerGroupsNotifier.new,
);

class GameNotifier extends Notifier<GameState?> {
  @override
  GameState? build() {
    return ref.read(storageServiceProvider).loadActiveGame();
  }

  Future<void> _commit(GameState? next) async {
    state = next;
    await ref.read(storageServiceProvider).saveActiveGame(next);
    final privacy = ref.read(privacyServiceProvider);
    final isActive = next != null && next.isResumable;
    await privacy.setWakeLock(isActive);
    final isPrivateScreen = next != null &&
        (next.phase == GamePhase.roleReveal ||
            next.phase == GamePhase.nightPassTurn ||
            next.phase == GamePhase.judgeTurn);
    await privacy.setSecureScreen(isPrivateScreen);
  }

  Future<void> startMatch({
    required List<String> playerNames,
    required GameConfig config,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final cleanNames = playerNames.map((n) => n.trim()).toList(growable: false);
    await ref.read(storageServiceProvider).saveLastPlayers(cleanNames);
    final match = GameEngine.startMatch(
      playerNames: cleanNames,
      config: config,
      nowMs: now,
    );
    await _commit(match);
  }

  Future<void> revealCurrentRole() async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.revealCurrentRole(
        current,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> confirmRoleViewed() async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.confirmRoleViewed(
        current,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> unlockNightPassTurn() async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.unlockNightPassTurn(
        current,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> submitPassAndPlayNightAction(NightAction action) async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.submitPassAndPlayNightAction(
        state: current,
        action: action,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> submitModeratorNightActions(List<NightAction> actions) async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.submitModeratorNightActions(
        state: current,
        actions: actions,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> proceedFromDaySummary() async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.proceedFromDaySummary(
        current,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> toggleDiscussionTimer() async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.toggleDiscussionTimer(
        current,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> extendDiscussionTimer(int extraSeconds) async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.extendDiscussionTimer(
        current,
        extraSeconds,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> enterVoting() async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.enterVoting(current, DateTime.now().millisecondsSinceEpoch),
    );
  }

  Future<void> submitOpenVoteTally({
    required Map<String, int> tallies,
    required int skipVotes,
  }) async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.submitOpenVoteTally(
        state: current,
        tallies: tallies,
        skipVotes: skipVotes,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> submitSecretBallot({
    required String voterId,
    required String? targetId,
  }) async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.submitSecretBallot(
        state: current,
        voterId: voterId,
        targetId: targetId,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> proceedFromEliminationResult() async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.proceedFromEliminationResult(
        current,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> unlockJudgeTurn() async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.unlockJudgeTurn(
        current,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> submitPassAndPlayJudgeChoice({
    required String actorId,
    required String? targetId,
  }) async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.submitPassAndPlayJudgeChoice(
        state: current,
        actorId: actorId,
        targetId: targetId,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> submitModeratorJudgeChoice({
    required String judgeId,
    required String? targetId,
  }) async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.submitModeratorJudgeChoice(
        state: current,
        judgeId: judgeId,
        targetId: targetId,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> proceedFromJudgeResult() async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.proceedFromJudgeResult(
        current,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> removePlayerMidGame(String playerId) async {
    final current = state;
    if (current == null) return;
    await _commit(
      GameEngine.removePlayerMidGame(
        current,
        playerId,
        DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> abandonMatch() async {
    await _commit(null);
  }
}

final gameProvider =
    NotifierProvider<GameNotifier, GameState?>(GameNotifier.new);
