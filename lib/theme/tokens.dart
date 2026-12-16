import 'package:flutter/material.dart';

/// Mirrors `/design/tokens.json`. Keep in sync by hand.
abstract final class WpTokens {
  static const Color brandPrimary = Color(0xFFD4A017);
  static const Color brandPrimaryHover = Color(0xFFC08E10);
  static const Color brandPrimaryPressed = Color(0xFFA87A0C);
  static const Color brandPrimaryForeground = Color(0xFF1A160F);
  static const Color brandPrimaryMuted = Color(0xFFE8C96A);

  static const Color darkSurface = Color(0xFF100E0C);
  static const Color darkSurfaceRaised = Color(0xFF1A1714);
  static const Color darkSurfaceOverlay = Color(0xFF24211C);
  static const Color darkBorder = Color(0xFF3A352C);
  static const Color darkBorderStrong = Color(0xFF5C5346);
  static const Color darkTextPrimary = Color(0xFFF4EFE6);
  static const Color darkTextMuted = Color(0xFFA39A8C);
  static const Color darkTextInverse = Color(0xFF100E0C);

  static const Color lightSurface = Color(0xFFF4F6F8);
  static const Color lightSurfaceRaised = Color(0xFFFFFFFF);
  static const Color lightSurfaceOverlay = Color(0xFFE8ECF0);
  static const Color lightBorder = Color(0xFFE2E6EB);
  static const Color lightBorderStrong = Color(0xFFC5CCD4);
  static const Color lightTextPrimary = Color(0xFF1A1D21);
  static const Color lightTextMuted = Color(0xFF5E6772);
  static const Color lightTextInverse = Color(0xFFF4F6F8);

  static const Color success = Color(0xFF1F9D6A);
  static const Color successMuted = Color(0xFFD1F0E3);
  static const Color successForeground = Color(0xFF043322);
  static const Color warning = Color(0xFFD97706);
  static const Color warningMuted = Color(0xFFFDE8C8);
  static const Color warningForeground = Color(0xFF5C3102);
  static const Color danger = Color(0xFFC2412D);
  static const Color dangerMuted = Color(0xFFF8D4CE);
  static const Color dangerForeground = Color(0xFF4A120A);
  static const Color info = Color(0xFF2A7A8C);
  static const Color infoMuted = Color(0xFFD4EEF3);
  static const Color infoForeground = Color(0xFF0C333C);

  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space5 = 24;
  static const double space6 = 32;
  static const double space7 = 48;
  static const double space8 = 64;

  static const double radiusSm = 6;
  static const double radiusMd = 10;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusPill = 999;

  static const double fontXs = 12;
  static const double fontSm = 14;
  static const double fontMd = 16;
  static const double fontLg = 18;
  static const double fontXl = 20;
  static const double fontDisplay = 28;
  static const double fontHero = 36;

  static const Duration motionFast = Duration(milliseconds: 150);
  static const Duration motionBase = Duration(milliseconds: 200);
  static const Duration motionSlow = Duration(milliseconds: 250);

  static const Curve motionEase = Cubic(0.2, 0.8, 0.2, 1);

  static const double minTapTarget = 48;
}

enum SurfaceTheme { venue, office }
