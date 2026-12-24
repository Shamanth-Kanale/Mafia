import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Handles active-match wake lock and Android FLAG_SECURE privacy channel.
class PrivacyService {
  const PrivacyService();

  static const MethodChannel _secureChannel =
      MethodChannel('com.noir.mafia/privacy');

  Future<void> setWakeLock(bool enabled) async {
    try {
      await WakelockPlus.toggle(enable: enabled);
    } catch (_) {
      // Safe no-op in widget tests or unsupported platforms.
    }
  }

  Future<void> setSecureScreen(bool secure) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _secureChannel.invokeMethod<void>('setSecure', {'secure': secure});
    } catch (_) {
      // Channel gracefully degrades if native handler is unavailable.
    }
  }
}
