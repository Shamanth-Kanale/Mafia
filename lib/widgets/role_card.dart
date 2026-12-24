import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/role.dart';
import '../theme/app_colors.dart';
import '../theme/noir_theme.dart';

class RoleCard extends StatefulWidget {
  const RoleCard({
    super.key,
    required this.role,
    this.teammateNames = const [],
    this.initiallyFlipped = true,
  });

  final RoleId role;
  final List<String> teammateNames;
  final bool initiallyFlipped;

  @override
  State<RoleCard> createState() => _RoleCardState();
}

class _RoleCardState extends State<RoleCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    if (widget.initiallyFlipped) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _teamColor(Team team) {
    switch (team) {
      case Team.mafia:
        return AppColors.crimsonText;
      case Team.town:
        return AppColors.gold;
      case Team.solo:
        return AppColors.warning;
    }
  }

  String _teamLabel(Team team) {
    switch (team) {
      case Team.mafia:
        return 'MAFIA TEAM';
      case Team.town:
        return 'TOWN TEAM';
      case Team.solo:
        return 'SOLO ROLE';
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.role.info;
    final accent = _teamColor(info.team);

    return GestureDetector(
      onTap: () {
        if (_controller.isCompleted) {
          _controller.reverse();
        } else {
          _controller.forward();
        }
      },
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final angle = _controller.value * math.pi;
          final showFront = angle > (math.pi / 2);
          final transform = Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle);

          return Transform(
            alignment: Alignment.center,
            transform: transform,
            child: showFront
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: _buildFront(info, accent),
                  )
                : _buildBack(),
          );
        },
      ),
    );
  }

  Widget _buildBack() {
    return Container(
      constraints: const BoxConstraints(minHeight: 340, maxWidth: 320),
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.goldDim, width: 1.5),
      ),
      child: Center(
        child: SvgPicture.asset(
          'assets/svg/card_back.svg',
          width: 150,
          height: 225,
        ),
      ),
    );
  }

  Widget _buildFront(RoleInfo info, Color accent) {
    return Container(
      constraints: const BoxConstraints(minHeight: 340, maxWidth: 320),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.7), width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: accent.withValues(alpha: 0.5)),
            ),
            child: Text(
              _teamLabel(info.team),
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 18),
          SvgPicture.asset(info.svgAsset, width: 112, height: 112),
          const SizedBox(height: 16),
          Text(
            info.name,
            style: NoirTheme.displayHeading(size: 30, color: AppColors.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            info.shortObjective,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 15,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          if (widget.teammateNames.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            const Text(
              'FELLOW MAFIA',
              style: TextStyle(
                color: AppColors.crimsonText,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: widget.teammateNames
                  .map(
                    (name) => Chip(
                      backgroundColor: AppColors.surfaceElevated,
                      side: const BorderSide(color: AppColors.border),
                      label: Text(
                        name,
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}
