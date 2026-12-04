import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'brand_mark.dart';

/// Compact brand bar shared by the app's main tabs.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String eyebrow;

  const ScreenHeader({super.key, required this.title, this.eyebrow = 'CREDIX'});

  /// Set by the shell so the avatar opens the Account tab.
  static VoidCallback? onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(0, AppSpacing.sm, 0, AppSpacing.md),
      child: Row(
        children: [
          BrandMark(size: 36),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CREDIX', style: TextStyle(color: AppColors.textPrimary, fontSize: 15, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: 0.4)),
                SizedBox(height: 3),
                Text(title, style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.1, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: AppThemeController.mode,
            builder: (context, mode, _) => IconButton(
              tooltip: mode == ThemeMode.dark ? 'Switch to light mode' : 'Switch to dark mode',
              onPressed: () => AppThemeController.setDarkMode(mode != ThemeMode.dark),
              icon: Icon(
                mode == ThemeMode.dark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                color: AppColors.textSecondary,
                size: 21,
              ),
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(minWidth: 40, minHeight: 44),
            ),
          ),
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No new notifications (mock).'))),
            icon: Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary, size: 23),
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: 44, minHeight: 44),
          ),
          InkWell(
            onTap: () => ScreenHeader.onProfileTap?.call(),
            customBorder: CircleBorder(),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.accentSoft,
              child: Icon(Icons.person_rounded, size: 19, color: AppColors.accentDark),
            ),
          ),
        ],
      ),
    );
  }
}
