import 'package:flutter/material.dart';

class AppColors {
  // Brand Gold Accent (legacy `crimson*` names preserved as gold aliases)
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldDark = Color(0xFF9C791D);
  static const Color goldLight = Color(0xFFF5D76E);
  static const Color goldMuted = Color(0x26D4AF37);
  static const Color onGold = Color(0xFF090909);

  static const Color crimson = gold;
  static const Color crimsonDark = goldDark;
  static const Color crimsonLight = goldLight;
  static const Color crimsonMuted = goldMuted;

  // Dark Theme Palette (Black & Gold)
  static const Color darkBackground = Color(0xFF090909);
  static const Color darkSurface = Color(0xFF191919);
  static const Color darkSurfaceElevated = Color(0xFF222222);
  static const Color darkBorder = Color(0xFF303030);
  static const Color darkBorderSubtle = Color(0xFF1E1E1E);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFA8A8A8);
  static const Color darkTextMuted = Color(0xFF737373);

  // Light Theme Palette (Warm Cream & Gold)
  static const Color lightBackground = Color(0xFFFAF8F3);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF3EFE4);
  static const Color lightBorder = Color(0xFFDCD3BC);
  static const Color lightBorderSubtle = Color(0xFFECE6D6);
  static const Color lightTextPrimary = Color(0xFF14110A);
  static const Color lightTextSecondary = Color(0xFF5D5340);
  static const Color lightTextMuted = Color(0xFF8A7E65);

  // Status & Utility Colors
  static const Color success = Color(0xFF65C98B);
  static const Color warning = Color(0xFFF5D76E);
  static const Color error = Color(0xFFE57373);
}
