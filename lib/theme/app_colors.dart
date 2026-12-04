import 'package:flutter/material.dart';

/// Shared semantic palette for the student and advisor applications.
/// The active mode is set by [AppThemeController] before rebuilding the app.
abstract final class AppColors {
  static bool darkMode = false;

  static Color get background => _color(0xFFF5F7F4, 0xFF0D1511);
  static Color get surface => _color(0xFFFFFFFF, 0xFF16211B);
  static Color get surfaceElevated => _color(0xFFFFFFFF, 0xFF1B2821);
  static Color get surfaceVariant => _color(0xFFEEF3EF, 0xFF24332B);
  static Color get cardBackground => _color(0xFFFFFFFF, 0xFF19251E);
  static Color get border => _color(0xFFDCE5DD, 0xFF34463B);

  static Color get textPrimary => _color(0xFF18251E, 0xFFF0F5F1);
  static Color get textSecondary => _color(0xFF65736A, 0xFFB3C1B8);
  static Color get textDisabled => _color(0xFF7C8980, 0xFF87968D);
  static Color get textTertiary => _color(0xFF7C8980, 0xFF87968D);

  static Color get accent => _color(0xFF176B4B, 0xFF49BD7D);
  static Color get accentLight => _color(0xFF176B4B, 0xFF62CF91);
  static Color get accentDark => _color(0xFF10563C, 0xFF8BE0AE);
  static Color get onAccent => _color(0xFFFFFFFF, 0xFF0B2718);
  static Color get accentSoft => _color(0xFFE4F2E9, 0xFF203D2E);
  static Color get accentContainer => _color(0xFFE4F2E9, 0xFF203D2E);
  static Color get sliderAccent => _color(0xFF176B4B, 0xFF49BD7D);

  static Color get danger => _color(0xFFB43F3F, 0xFFF08A84);
  static Color get dangerSoft => _color(0xFFFBECEC, 0xFF47292A);
  static Color get warning => _color(0xFFA96C13, 0xFFE8BC67);
  static Color get error => _color(0xFFB43F3F, 0xFFF08A84);
  static Color get info => _color(0xFF3B82F6, 0xFF83B5FF);
  static Color get success => _color(0xFF176B4B, 0xFF49BD7D);

  static Color get autoApprovedBg => _color(0xFFE4F2E9, 0xFF203D2E);
  static Color get autoApprovedFg => _color(0xFF176B4B, 0xFF8BE0AE);
  static Color get flaggedBg => _color(0xFFFBECEC, 0xFF47292A);
  static Color get flaggedFg => _color(0xFFB43F3F, 0xFFF08A84);
  static Color get statusReviewedBg => autoApprovedBg;
  static Color get statusReviewedFg => autoApprovedFg;

  static Color get groupI => _color(0xFF176B4B, 0xFF8BE0AE);
  static Color get groupII => _color(0xFF3B82F6, 0xFF83B5FF);
  static Color get groupIII => _color(0xFFF59E0B, 0xFFE8BC67);
  static Color get statusPendingBg => _color(0xFFFFF2D8, 0xFF45371F);
  static Color get statusPendingFg => _color(0xFFA96C13, 0xFFF2C96E);
  static Color get statusAutoApprovedBg => autoApprovedBg;
  static Color get statusAutoApprovedFg => autoApprovedFg;
  static Color get statusFlaggedBg => flaggedBg;
  static Color get statusFlaggedFg => flaggedFg;
  static Color get statusRejectedBg => _color(0xFFFBECEC, 0xFF47292A);
  static Color get statusRejectedFg => _color(0xFFB43F3F, 0xFFF08A84);

  static Color get divider => _color(0xFFE6ECE7, 0xFF2B3A31);
  static Color get whiteBorder => border;
  static Color get buttonPrimary => accent;
  static Color get onButtonPrimary => onAccent;

  static Color _color(int light, int dark) =>
      Color(darkMode ? dark : light);
}
