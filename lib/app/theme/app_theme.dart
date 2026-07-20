import 'package:flutter/material.dart';
import 'light_theme.dart';
import 'dark_theme.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => lightTheme;
  static ThemeData get dark => darkTheme;

  // --- Design System Constants ---

  // Consistent Spacing System (Paddings/Margins)
  static const double space2 = 2.0;
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;
  static const double space48 = 48.0;
  static const double space64 = 64.0;

  // Consistent Rounded Corner Radii
  static const double radius4 = 4.0;
  static const double radius8 = 8.0;
  static const double radius12 = 12.0;
  static const double radius16 = 16.0;
  static const double radius20 = 20.0;
  static const double radius24 = 24.0;
  static const double radius32 = 32.0;
  static const double radiusCircular = 999.0;

  static final BorderRadius borderRadiusSmall = BorderRadius.circular(radius8);
  static final BorderRadius borderRadiusMedium = BorderRadius.circular(radius12);
  static final BorderRadius borderRadiusLarge = BorderRadius.circular(radius16);
  static final BorderRadius borderRadiusExtraLarge = BorderRadius.circular(radius24);
}
