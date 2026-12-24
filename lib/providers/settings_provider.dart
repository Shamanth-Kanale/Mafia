import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/storage_service.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('storageServiceProvider must be overridden in main.dart');
});

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    return ref.read(storageServiceProvider).loadSettings();
  }

  Future<void> update(AppSettings next) async {
    state = next;
    await ref.read(storageServiceProvider).saveSettings(next);
  }

  Future<void> toggleSound() =>
      update(state.copyWith(soundEnabled: !state.soundEnabled));

  Future<void> toggleHaptics() =>
      update(state.copyWith(hapticsEnabled: !state.hapticsEnabled));

  Future<void> toggleReleaseToHide() =>
      update(state.copyWith(releaseToHideEnabled: !state.releaseToHideEnabled));

  Future<void> toggleDimNightScreen() =>
      update(state.copyWith(dimNightScreen: !state.dimNightScreen));
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
