import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // --- Global Core Color Palette ---
  static const Color primaryGreen = Color(0xFF0FA968);   // Main Health Green
  static const Color secondaryGreen = Color(0xFFE8F8F0); // Soft Accent Green
  static const Color blue = Color(0xFF0EA5E9);           // AI/Info Blue
  static const Color orange = Color(0xFFFF8B66);         // Food/Warm Orange
  static const Color red = Color(0xFFEF4444);            // Accent/Alert Red

  // --- Theme Specific Colors ---

  // Light Mode Colors
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color textPrimaryLight = Color(0xFF1E293B);
  static const Color textSecondaryLight = Color(0xFF64748B);
  static const Color borderLight = Color(0xFFE2E8F0);

  // Dark Mode Colors
  static const Color backgroundDark = Color(0xFF0F172A);
  static const Color cardDark = Color(0xFF1E293B);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color borderDark = Color(0xFF334155);

  // --- Semantic Colors ---
  static const Color success = primaryGreen;
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = red;
  static const Color info = blue;

  // --- Theme Aliases (to ensure compatibility with existing ThemeData configurations) ---
  static const Color primary = primaryGreen;
  static const Color primaryContainer = secondaryGreen;
  static const Color primaryDark = Color(0xFF0B5A37);

  static const Color secondary = orange;
  static const Color secondaryContainer = Color(0xFFFFECE6);

  static const Color surfaceLight = cardLight;
  static const Color surfaceDark = cardDark;

  // --- Shadows ---
  static List<BoxShadow> shadowLight = [
    BoxShadow(
      color: const Color(0x0A0F172A),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> shadowDark = [
    BoxShadow(
      color: const Color(0x33000000),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];
}
