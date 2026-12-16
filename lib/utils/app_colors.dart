import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFF050A18);
  static const Color surface = Color(0xFF0D1427);
  static const Color surfaceLight = Color(0xFF131D35);
  static const Color accent = Color(0xFF3B7EFF);
  static const Color accentPurple = Color(0xFF7B5AFF);
  static const Color accentCyan = Color(0xFF00D4FF);
  static const Color success = Color(0xFF00C896);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8A9CC8);
  static const Color textMuted = Color(0xFF3D5080);
  static const Color border = Color(0xFF1A2A4A);
  static const Color glassWhite = Color(0x14FFFFFF);
  static const Color glassBorder = Color(0x22FFFFFF);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3B7EFF), Color(0xFF7B5AFF)],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF070E1F), Color(0xFF050A18)],
  );

  static const LinearGradient glowGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x553B7EFF), Color(0x557B5AFF)],
  );

  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF00C896), Color(0xFF00A878)],
  );
}