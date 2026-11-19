import 'package:flutter/material.dart';

/// Centralized dimensional constants, responsive breakpoints,
/// border radiuses, and padding constraints for the KKV Cotton application.
class AppDimensions {
  AppDimensions._();

  // Responsive Breakpoints (Section 4 of Master Specification)
  static const double smallMobileBreakpoint = 360.0;
  static const double mobileBreakpoint = 600.0;
  static const double tabletBreakpoint = 1024.0;
  static const double desktopBreakpoint = 1440.0;

  // Max Container Widths
  static const double maxContentWidth = 1320.0;
  static const double maxFormWidth = 480.0;
  static const double maxDialogWidth = 560.0;

  // Spacing Units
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

  // Border Radii
  static const double radiusSmall = 6.0;
  static const double radiusMedium = 10.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 24.0;
  static const double radiusFull = 999.0;

  static final BorderRadius borderRadiusSmall = BorderRadius.circular(radiusSmall);
  static final BorderRadius borderRadiusMedium = BorderRadius.circular(radiusMedium);
  static final BorderRadius borderRadiusLarge = BorderRadius.circular(radiusLarge);
  static final BorderRadius borderRadiusXLarge = BorderRadius.circular(radiusXLarge);
  static final BorderRadius borderRadiusFull = BorderRadius.circular(radiusFull);

  // Touch Target Minimum
  static const double minTouchTarget = 48.0;

  // Header & Navigation Heights
  static const double desktopHeaderHeight = 76.0;
  static const double mobileAppBarHeight = 56.0;
  static const double bottomNavBarHeight = 64.0;
}
