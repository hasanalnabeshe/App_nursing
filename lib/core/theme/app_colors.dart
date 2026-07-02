import 'package:flutter/material.dart';

/// Calm, medical-inspired palette (blue / white / green) shared by the
/// light and dark themes in [AppTheme].
class AppColors {
  AppColors._();

  // Brand
  static const Color primaryBlue = Color(0xFF0F6FC5);
  static const Color primaryBlueDark = Color(0xFF74B9FF);
  static const Color secondaryGreen = Color(0xFF2E9E6B);
  static const Color secondaryGreenDark = Color(0xFF6FCF97);
  static const Color accentTeal = Color(0xFF17A2A2);

  // Neutral / surfaces
  static const Color lightBackground = Color(0xFFF6F9FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color darkBackground = Color(0xFF0E1620);
  static const Color darkSurface = Color(0xFF16212C);

  // Semantic
  static const Color success = Color(0xFF2E9E6B);
  static const Color warning = Color(0xFFE0A100);
  static const Color error = Color(0xFFD64545);
  static const Color info = Color(0xFF0F6FC5);

  // Text
  static const Color textPrimaryLight = Color(0xFF14202B);
  static const Color textSecondaryLight = Color(0xFF5A6B7A);
  static const Color textPrimaryDark = Color(0xFFEAF1F8);
  static const Color textSecondaryDark = Color(0xFFA9BAC8);

  // Votes
  static const Color upvote = secondaryGreen;
  static const Color downvote = error;

  // Points / badges
  static const Color gold = Color(0xFFE0A100);
  static const Color silver = Color(0xFFA6ADBB);
  static const Color bronze = Color(0xFFCD7F32);
}
