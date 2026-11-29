// UniPath Typography System
// Font: Roboto (default Material Design font, NOT Inter)
// No title case on every header, sentence case headers
// No all-caps subheaders
// No serif for dashboards

library;

import 'package:flutter/material.dart';

/// Text themes for different contexts
class UniPathTypography {
  /// Build a full TextTheme for the app
  static TextTheme buildTextTheme() {
    return TextTheme(
      displayLarge: _displayLarge,
      displayMedium: _displayMedium,
      displaySmall: _displaySmall,
      headlineLarge: _headlineLarge,
      headlineMedium: _headlineMedium,
      headlineSmall: _headlineSmall,
      bodyLarge: _bodyLarge,
      bodyMedium: _bodyMedium,
      bodySmall: _bodySmall,
      titleLarge: _titleLarge,
      titleMedium: _titleMedium,
      titleSmall: _titleSmall,
      labelLarge: _labelLarge,
      labelMedium: _labelMedium,
      labelSmall: _labelSmall,
    );
  }

  /// ===== Display Styles =====
  static final _displayLarge = TextStyle(
    fontSize: 56.0,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.5,
    height: 1.2,
    fontFamily: 'Roboto',
  );

  static final _displayMedium = TextStyle(
    fontSize: 45.0,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.3,
    height: 1.3,
    fontFamily: 'Roboto',
  );

  static final _displaySmall = TextStyle(
    fontSize: 36.0,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.2,
    height: 1.4,
    fontFamily: 'Roboto',
  );

  /// ===== Headline Styles =====
  static final _headlineLarge = TextStyle(
    fontSize: 32.0,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.3,
    height: 1.35,
    fontFamily: 'Roboto',
  );

  static final _headlineMedium = TextStyle(
    fontSize: 28.0,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.2,
    height: 1.4,
    fontFamily: 'Roboto',
  );

  static final _headlineSmall = TextStyle(
    fontSize: 24.0,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.15,
    height: 1.5,
    fontFamily: 'Roboto',
  );

  /// ===== Title Styles =====
  static final _titleLarge = TextStyle(
    fontSize: 22.0,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
    height: 1.4,
    fontFamily: 'Roboto',
  );

  static final _titleMedium = TextStyle(
    fontSize: 18.0,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.05,
    height: 1.5,
    fontFamily: 'Roboto',
  );

  static final _titleSmall = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.5,
    fontFamily: 'Roboto',
  );

  /// ===== Body Styles =====
  static final _bodyLarge = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w400,
    height: 1.6,
    fontFamily: 'Roboto',
  );

  static final _bodyMedium = TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    height: 1.6,
    fontFamily: 'Roboto',
  );

  static final _bodySmall = TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    height: 1.6,
    fontFamily: 'Roboto',
  );

  /// ===== Label Styles =====
  static final _labelLarge = TextStyle(
    fontSize: 14.0,
    fontWeight: FontWeight.w500,
    height: 1.5,
    fontFamily: 'Roboto',
  );

  static final _labelMedium = TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    height: 1.5,
    fontFamily: 'Roboto',
  );

  static final _labelSmall = TextStyle(
    fontSize: 10.0,
    fontWeight: FontWeight.w600,
    height: 1.4,
    fontFamily: 'Roboto',
  );

}