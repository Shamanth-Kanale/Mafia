import 'dart:async';

import 'package:flutter/material.dart';

import '../models/game_state.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';

/// Timestamp-based countdown widget that stays accurate across backgrounding
/// and never writes timer ticks to persistent storage.
class CountdownTimer extends StatefulWidget {
  const CountdownTimer({
    super.key,
    required this.timerState,
    this.onWarning,
    this.onExpired,
    this.fontSize = 56,
  });

  final TimerState timerState;
  final VoidCallback? onWarning;
  final VoidCallback? onExpired;
  final double fontSize;

  @override
  State<CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<CountdownTimer>
    with WidgetsBindingObserver {
  Timer? _uiTick;
  int _remainingMs = 0;
  bool _warned = false;
  bool _expired = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncNow();
    _startTicker();
  }

  @override
  void didUpdateWidget(covariant CountdownTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.timerState.phaseEndsAtMs != widget.timerState.phaseEndsAtMs ||
        oldWidget.timerState.isRunning != widget.timerState.isRunning ||
        oldWidget.timerState.totalDurationMs !=
            widget.timerState.totalDurationMs) {
      if (widget.timerState.remainingMsNow(DateTime.now().millisecondsSinceEpoch) >
          30000) {
        _warned = false;
      }
      if (widget.timerState.remainingMsNow(DateTime.now().millisecondsSinceEpoch) >
          0) {
        _expired = false;
      }
      _syncNow();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncNow();
    }
  }

  void _startTicker() {
    _uiTick?.cancel();
    _uiTick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted && widget.timerState.isRunning) {
        _syncNow();
      }
    });
  }

  void _syncNow() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final next = widget.timerState.remainingMsNow(now);
    if (next != _remainingMs) {
      setState(() => _remainingMs = next);
    }
    if (widget.timerState.isRunning && next <= 30000 && next > 0 && !_warned) {
      _warned = true;
      widget.onWarning?.call();
    }
    if (widget.timerState.isRunning && next == 0 && !_expired) {
      _expired = true;
      widget.onExpired?.call();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _uiTick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds = (_remainingMs / 1000).ceil();
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    final text = '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    final isLow = totalSeconds <= 30 && totalSeconds > 0;
    final color = totalSeconds == 0
        ? AppColors.crimsonText
        : (isLow ? AppColors.warning : AppColors.gold);

    return Semantics(
      label: 'Remaining time $mins minutes $secs seconds',
      child: Text(
        text,
        style: NoirTheme.tabularTimer(size: widget.fontSize, color: color),
      ),
    );
  }
}
