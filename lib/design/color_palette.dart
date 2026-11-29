// UniPath Color Palette - Premium Liquid-Glass Design System
// Accent: #5B21B6 (Deep Purple)
// Neutrals: Zinc/Slate palette (avoiding pure black)

import 'package:flutter/material.dart';

class UniPathColors {
  // Accent color
  static const Color accent = Color(0xFF5B21B6);
  static const Color accentLight = Color(0xFF7A34C2);
  static const Color accentHover = Color(0xFF4A189D);

  // Zinc/Slate neutrals - avoiding pure black (#000)
  // Slate 50 - #FAFAFF (very light surface)
  static const Color slate50 = Color(0xFFFAFAFF);
  // Slate 100 - #F0F0F8 (light surface)
  static const Color slate100 = Color(0xFFF0F0F8);
  // Slate 200 - #E4E4EC (medium light)
  static const Color slate200 = Color(0xFFE4E4EC);
  // Slate 300 - #C5C5D0 (muted)
  static const Color slate300 = Color(0xFFC5C5D0);
  // Slate 400 - #9A9AAE (muted medium)
  static const Color slate400 = Color(0xFF9A9AAE);
  // Slate 500 - #71717A (on-surface)
  static const Color slate500 = Color(0xFF71717A);
  // Slate 600 - #52525B (on-surface variant)
  static const Color slate600 = Color(0xFF52525B);
  // Slate 700 - #3F3F4A (on-surface secondary)
  static const Color slate700 = Color(0xFF3F3F4A);
  // Slate 800 - #27272A (dark surface, not pure black)
  static const Color slate800 = Color(0xFF27272A);
  // Slate 900 - #18181B (darkest, not pure black)
  static const Color slate900 = Color(0xFF18181B);

  // Surface colors
  static const Color surface = Color(0xFFF9FAFC);
  static const Color surfaceDark = Color(0xFF18181B);

  // On-surface colors
  static const Color onSurface = Color(0xFF18181B);
  static const Color onSurfaceVariant = Color(0xFF52525B);
  static const Color onSurfaceDisabled = Color(0xFF9A9AAE);

  // Glass-specific colors
  static const Color glassBorder = Color(0xFFFFFFFF); // White with opacity handled separately
  static const Color glassShadow = Color(0xFF1A1A2E); // Subtle purple-tinted shadow base
  static const Color glassInnerHighlight = Color(0xFFFFFFFF); // White inner highlight

  // Error/success/status
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFEAB308);

  // Transparent variants for opacity
  static Color glassBackground(double opacity) =>
      Color(0x1A000000).withValues(alpha: opacity);
  static Color glassShadowColor(double opacity) =>
      UniPathColors.glassShadow.withValues(alpha: opacity);
}