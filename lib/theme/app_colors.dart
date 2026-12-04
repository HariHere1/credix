import 'package:flutter/material.dart';

/// Shared semantic palette for the student and advisor applications.
/// The active mode is set by [AppThemeController] before rebuilding the app.
abstract final class AppColors {
  static bool darkMode = false;

  static Color get background => _color(0xFFF5F7F4, 0xFF111613);
  static Color get surface => _color(0xFFFFFFFF, 0xFF191F1B);
  static Color get surfaceElevated => _color(0xFFFFFFFF, 0xFF202823);
  static Color get surfaceVariant => _color(0xFFEEF3EF, 0xFF29332D);
  static Color get cardBackground => _color(0xFFFFFFFF, 0xFF1C231F);
  static Color get border => _color(0xFFDCE5DD, 0xFF39463E);

  static Color get textPrimary => _color(0xFF18251E, 0xFFF2F5F2);
  static Color get textSecondary => _color(0xFF65736A, 0xFFB8C2BB);
  static Color get textDisabled => _color(0xFF7C8980, 0xFF89948D);
  static Color get textTertiary => _color(0xFF7C8980, 0xFF89948D);

  static Color get accent => _color(0xFF176B4B, 0xFF58C987);
  static Color get accentLight => _color(0xFF176B4B, 0xFF73D99C);
  static Color get accentDark => _color(0xFF10563C, 0xFF9CE5B6);
  static Color get onAccent => _color(0xFFFFFFFF, 0xFF102318);
  static Color get accentSoft => _color(0xFFE4F2E9, 0xFF263A2E);
  static Color get accentContainer => _color(0xFFE4F2E9, 0xFF263A2E);
  static Color get sliderAccent => _color(0xFF176B4B, 0xFF58C987);

  static Color get danger => _color(0xFFB43F3F, 0xFFFF938B);
  static Color get dangerSoft => _color(0xFFFBECEC, 0xFF382526);
  static Color get warning => _color(0xFFA96C13, 0xFFECC778);
  static Color get error => _color(0xFFB43F3F, 0xFFFF938B);
  static Color get info => _color(0xFF3B82F6, 0xFF91BFFF);
  static Color get success => _color(0xFF176B4B, 0xFF58C987);

  static Color get autoApprovedBg => _color(0xFFE4F2E9, 0xFF263A2E);
  static Color get autoApprovedFg => _color(0xFF176B4B, 0xFF9CE5B6);
  static Color get flaggedBg => _color(0xFFFBECEC, 0xFF382526);
  static Color get flaggedFg => _color(0xFFB43F3F, 0xFFFF938B);
  static Color get statusReviewedBg => autoApprovedBg;
  static Color get statusReviewedFg => autoApprovedFg;

  static Color get groupI => _color(0xFF176B4B, 0xFF8BE0AE);
  static Color get groupII => _color(0xFF3B82F6, 0xFF91BFFF);
  static Color get groupIII => _color(0xFFF59E0B, 0xFFECC778);
  static Color get statusPendingBg => _color(0xFFFFF2D8, 0xFF3C3322);
  static Color get statusPendingFg => _color(0xFFA96C13, 0xFFF0CE7E);
  static Color get statusAutoApprovedBg => autoApprovedBg;
  static Color get statusAutoApprovedFg => autoApprovedFg;
  static Color get statusFlaggedBg => flaggedBg;
  static Color get statusFlaggedFg => flaggedFg;
  static Color get statusRejectedBg => _color(0xFFFBECEC, 0xFF382526);
  static Color get statusRejectedFg => _color(0xFFB43F3F, 0xFFFF938B);

  static Color get divider => _color(0xFFE6ECE7, 0xFF303B34);
  static Color get whiteBorder => border;
  static Color get buttonPrimary => accent;
  static Color get onButtonPrimary => onAccent;

  static Color _color(int light, int dark) =>
      Color(darkMode ? dark : light);
}
