import 'package:flutter/material.dart';

/// Brand colors used across the carbon survey UI. Centralised so we can
/// refactor or theme later without grepping the codebase.
class AppColors {
  AppColors._();

  /// Top app bar background.
  static const appBarBackground = Color(0xFF1F2A6E);

  /// Primary action button + section/group titles.
  static const primary = Color(0xFF4A5BA9);

  /// Section progress bar (active portion).
  static const progressActive = Color(0xFFE85D5D);
}
