import 'package:flutter/material.dart';

/// Shared semantic palette for the student and advisor applications.
/// The active mode is set by [AppThemeController] before rebuilding the app.
abstract final class AppColors {
  static bool darkMode = false;

  static Color get background => _color(0xFFF4F8F6, 0xFF0E1512);
  static Color get surface => _color(0xFFFFFFFF, 0xFF16201B);
  static Color get surfaceElevated => _color(0xFFFFFFFF, 0xFF16201B);
  static Color get surfaceVariant => _color(0xFFEAF1ED, 0xFF202C26);
  static Color get cardBackground => _color(0xFFFFFFFF, 0xFF16201B);
  static Color get border => _color(0xFFDCE5DD, 0xFF39463E);

  static Color get textPrimary => _color(0xFF14201B, 0xFFF2F5F2);
  static Color get textSecondary => _color(0xFF5F6B66, 0xFFA7B5AE);
  static Color get textDisabled => textSecondary;
  static Color get textTertiary => _color(0xFF7C8980, 0xFF89948D);

  static Color get accent => _color(0xFF14A06F, 0xFF4ADE9B);
  static Color get accentLight => _color(0xFF14A06F, 0xFF4ADE9B);
  static Color get accentDark => _color(0xFF0F6B4F, 0xFF4ADE9B);
  static Color get onAccent => _color(0xFFFFFFFF, 0xFF06281B);
  static Color get accentSoft => _color(0xFFE4F2E9, 0xFF263A2E);
  static Color get accentContainer => _color(0xFFE4F2E9, 0xFF263A2E);
  static Color get sliderAccent => _color(0xFF176B4B, 0xFF58C987);

  static Color get danger => _color(0xFFB43F3F, 0xFFFF938B);
  static Color get dangerSoft => _color(0xFFFDECEC, 0xFF382526);
  static Color get warning => _color(0xFFA96C13, 0xFFECC778);
  static Color get error => _color(0xFFB43F3F, 0xFFFF938B);
  static Color get info => _color(0xFF3B82F6, 0xFF91BFFF);
  static Color get success => _color(0xFF176B4B, 0xFF58C987);

  static Color get autoApprovedBg => const Color(0xFFE3F4EC);
  static Color get autoApprovedFg => const Color(0xFF0F6B4F);
  static Color get flaggedBg => const Color(0xFFFDECEC);
  static Color get flaggedFg => const Color(0xFFB3261E);
  static Color get statusReviewedBg => autoApprovedBg;
  static Color get statusReviewedFg => autoApprovedFg;
  static const Color statusFlaggedBorder = Color(0xFFF4C7C3);
  static const Color statusPendingBorder = Color(0xFFF2DFA8);
  static const Color statusApprovedBorder = Color(0xFFBFE3D2);
  static const Color statusFlaggedLightSurface = Color(0xFFFDECEC);
  static const Color statusPendingLightSurface = Color(0xFFFFF4DB);
  static const Color statusApprovedLightSurface = Color(0xFFE3F4EC);

  static Color get groupI => _color(0xFF0F6B4F, 0xFF4ADE9B);
  static Color get groupII => _color(0xFF3B82F6, 0xFF91BFFF);
  static Color get groupIII => _color(0xFFF59E0B, 0xFFECC778);
  static Color get statusPendingBg => const Color(0xFFFFF4DB);
  static Color get statusPendingFg => const Color(0xFF8A5A00);
  static Color get statusAutoApprovedBg => autoApprovedBg;
  static Color get statusAutoApprovedFg => autoApprovedFg;
  static Color get statusFlaggedBg => flaggedBg;
  static Color get statusFlaggedFg => flaggedFg;
  static Color get statusRejectedBg => const Color(0xFFFDECEC);
  static Color get statusRejectedFg => const Color(0xFFB3261E);

  static Color get divider => _color(0xFFE6ECE7, 0xFF303B34);
  static Color get whiteBorder => border;
  static Color get buttonPrimary => accent;
  static Color get buttonPrimaryStrong => _color(0xFF0F6B4F, 0xFF4ADE9B);
  static Color get onButtonPrimary => onAccent;
  static Color get chipSelectedText => _color(0xFF0F6B4F, 0xFF06281B);

  static Color _color(int light, int dark) =>
      Color(darkMode ? dark : light);
}
