import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Press-and-hold privacy gate with a radial progress ring.
/// Completes only after holding for [holdDuration]; cancels on early release.
class HoldToReveal extends StatefulWidget {
  const HoldToReveal({
    super.key,
    required this.label,
    required this.onCompleted,
    this.onHoldStart,
    this.onHoldEnd,
    this.holdDuration = const Duration(milliseconds: 600),
    this.size = 176,
  });

  final String label;
  final VoidCallback onCompleted;
  final VoidCallback? onHoldStart;
  final VoidCallback? onHoldEnd;
  final Duration holdDuration;
  final double size;

  @override
  State<HoldToReveal> createState() => _HoldToRevealState();
}

class _HoldToRevealState extends State<HoldToReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _completedThisPress = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.holdDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_completedThisPress) {
          _completedThisPress = true;
          widget.onCompleted();
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDown(PointerDownEvent _) {
    _completedThisPress = false;
    widget.onHoldStart?.call();
    _controller.forward(from: 0);
  }

  void _handleUpOrCancel() {
    widget.onHoldEnd?.call();
    if (!_completedThisPress) {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      hint: 'Press and hold briefly to reveal your private screen',
      child: Listener(
        onPointerDown: _handleDown,
        onPointerUp: (_) => _handleUpOrCancel(),
        onPointerCancel: (_) => _handleUpOrCancel(),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: widget.size,
                    height: widget.size,
                    child: CircularProgressIndicator(
                      value: _controller.value,
                      strokeWidth: 6,
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.gold,
                      ),
                    ),
                  ),
                  Container(
                    width: widget.size - 22,
                    height: widget.size - 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(
                        color: _controller.value > 0
                            ? AppColors.gold
                            : AppColors.goldDim,
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(16),
                    child: child,
                  ),
                ],
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.fingerprint,
                  size: 40,
                  color: AppColors.gold,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
