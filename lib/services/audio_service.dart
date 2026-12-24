import 'package:flutter/services.dart';

/// Offline SFX & haptic cue wrapper.
/// Intentionally keeps all Night turn cues neutral/identical so observers
/// cannot deduce roles from audio or vibration patterns.
class AudioService {
  const AudioService();

  Future<void> playNeutralHaptic({required bool enabled}) async {
    if (!enabled) return;
    await HapticFeedback.lightImpact();
  }

  Future<void> playRevealHaptic({required bool enabled}) async {
    if (!enabled) return;
    await HapticFeedback.mediumImpact();
  }

  Future<void> playPhaseBell({required bool enabled}) async {
    if (!enabled) return;
    // System click serves as a zero-asset safe fallback until bundled audio
    // files are added to assets/audio/ and played via audioplayers.
    await SystemSound.play(SystemSoundType.click);
  }
}
