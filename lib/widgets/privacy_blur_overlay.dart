import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';

/// Covers the entire UI whenever the app goes inactive/paused so task-switcher
/// thumbnails never leak secret role cards.
class PrivacyBlurOverlay extends StatefulWidget {
  const PrivacyBlurOverlay({
    super.key,
    required this.child,
    required this.shouldShield,
  });

  final Widget child;
  final bool shouldShield;

  @override
  State<PrivacyBlurOverlay> createState() => _PrivacyBlurOverlayState();
}

class _PrivacyBlurOverlayState extends State<PrivacyBlurOverlay>
    with WidgetsBindingObserver {
  bool _obstructed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final hide = state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden;
    if (hide != _obstructed) {
      setState(() => _obstructed = hide);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_obstructed && widget.shouldShield)
          Positioned.fill(
            child: Material(
              color: AppColors.obsidian,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.visibility_off,
                      color: AppColors.gold,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Mafia',
                      style: NoirTheme.displayHeading(size: 32),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Screen hidden for privacy',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
