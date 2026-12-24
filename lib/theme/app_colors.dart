import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color obsidian = Color(0xFF0D0D12);
  static const Color surface = Color(0xFF16161F);
  static const Color surfaceElevated = Color(0xFF1F1F2C);
  static const Color border = Color(0xFF262636);

  // Use crimsonFill for filled buttons paired with textPrimary (~4.9:1).
  static const Color crimsonFill = Color(0xFFC82333);
  // Use crimsonText for text/badges/errors on obsidian/surface (WCAG AA safe).
  static const Color crimsonText = Color(0xFFE54857);

  static const Color gold = Color(0xFFD4AF37);
  static const Color goldDim = Color(0xFF8C7326);

  static const Color textPrimary = Color(0xFFF2F0EB);
  static const Color textMuted = Color(0xFF9A98A6);
  static const Color success = Color(0xFF5FB878);
  static const Color warning = Color(0xFFE6A23C);
}
